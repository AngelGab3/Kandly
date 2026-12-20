"""Structured LLM router with Protocol port for deterministic mocking."""

from __future__ import annotations

import base64
import json
import os
import re
import time
from collections.abc import Callable
from dataclasses import dataclass
from pathlib import Path
from typing import Any, Protocol, TypeVar

import structlog

from studio_worker.adapters.agy_cli import (
    is_agy_available,
    parse_agy_model,
    run_agy_prompt,
)
from studio_worker.adapters.local_models import get_local_registry, parse_local_spec
from studio_worker.config import ModelsConfig, ModelSpec, RoleConfig, load_models_config

# Lazy-loaded to keep idle daemon RSS well under 100 MB on M1 8 GB.
# Kept as a module-level hook so tests may patch `studio_worker.adapters.llm_router.litellm`.
litellm: Any | None = None


def _get_litellm() -> Any:
    global litellm
    if litellm is None:
        import litellm as _litellm

        litellm = _litellm
    return litellm

logger = structlog.get_logger(__name__)
T = TypeVar("T")

_PROVIDER_ENV_MAP = {
    "gemini": "GEMINI_API_KEY",
    "anthropic": "ANTHROPIC_API_KEY",
    "groq": "GROQ_API_KEY",
    "nvidia_nim": "NVIDIA_API_KEY",
    "openai": "OPENAI_API_KEY",
}

_RETRY_DELAYS = (4.0, 10.0, 18.0)


@dataclass(slots=True)
class RoleStatus:
    role: str
    primary_model: str
    primary_ready: bool
    fallback_model: str | None
    fallback_ready: bool


class LlmPort(Protocol):
    """Port interface implemented by ModelRouter and test doubles."""

    def has_ready_model(self, role: str) -> bool: ...
    def complete_json(self, role: str, system_prompt: str, user_prompt: str) -> dict[str, Any]: ...
    def inspect_image_json(
        self,
        role: str,
        image_path: Path,
        system_prompt: str,
        user_prompt: str,
    ) -> dict[str, Any]: ...
    def transcribe_audio(
        self,
        audio_path: Path,
        glossary_terms: list[str] | None = None,
    ) -> str: ...
    def embed_texts(self, texts: list[str], role: str = "embeddings") -> list[list[float]]: ...


def _repair_latex_escapes_in_json(chunk: str) -> str:
    """Escape unescaped LaTeX backslashes inside JSON strings without breaking valid JSON escapes."""
    # Escape sequences starting with b/f/n/r/t followed by a letter (e.g. \begin, \frac, \nabla, \rho, \theta, \tau, \times, \to)
    repaired = re.sub(r'(?<!\\)\\([bfnrt][a-zA-Z])', r"\\\\\1", chunk)
    # Escape any remaining non-JSON escape sequence (e.g. \ket, \draw, \psi, \sigma)
    return re.sub(r'(?<!\\)\\(?![\\"/bfnrtu])', r"\\\\", repaired)


def parse_json_response(raw: str) -> dict[str, Any]:
    """Strip markdown fences, repair unescaped LaTeX backslashes if needed, and parse JSON."""
    text = (raw or "").strip()
    if text.startswith("```"):
        text = re.sub(r"^```(?:json)?\s*", "", text)
        text = re.sub(r"\s*```$", "", text).strip()

    candidates = [text]
    start, end = text.find("{"), text.rfind("}")
    if start != -1 and end > start:
        candidates.append(text[start : end + 1])

    last_err: Exception | None = None
    for chunk in candidates:
        for attempt_chunk in (chunk, _repair_latex_escapes_in_json(chunk)):
            try:
                parsed = json.loads(attempt_chunk, strict=False)
                if isinstance(parsed, dict):
                    return dict(parsed)
                raise json.JSONDecodeError("Top-level JSON must be an object", attempt_chunk, 0)
            except json.JSONDecodeError as exc:
                last_err = exc
    assert last_err is not None
    raise last_err


def _is_retryable_error(exc: Exception) -> bool:
    msg = str(exc).lower()
    name = type(exc).__name__.lower()
    return any(
        tok in msg or tok in name
        for tok in ("429", "rate", "quota", "resource_exhausted", "temporarily", "timeout", "503", "502")
    )


class ModelRouter:
    """Routes completions, vision audits, audio transcription, and embeddings by cognitive role."""

    def __init__(self, models_cfg: ModelsConfig | None = None) -> None:
        self.cfg = models_cfg or load_models_config()

    @staticmethod
    def _provider_from_model(model_name: str) -> str:
        return model_name.split("/", 1)[0] if "/" in model_name else "openai"

    @classmethod
    def is_spec_ready(cls, spec: ModelSpec | None) -> bool:
        if spec is None:
            return False
        provider = cls._provider_from_model(spec.model)
        if provider == "local":
            return get_local_registry().is_spec_available(spec.model)
        if provider == "agy":
            return is_agy_available()
        env_var = _PROVIDER_ENV_MAP.get(provider)
        return bool(env_var and os.environ.get(env_var, "").strip())

    def get_role(self, role: str) -> RoleConfig:
        if role not in self.cfg.roles:
            raise KeyError(f"Unknown cognitive role '{role}' in models.yaml")
        return self.cfg.roles[role]

    def has_ready_model(self, role: str) -> bool:
        rc = self.get_role(role)
        return self.is_spec_ready(rc.primary) or self.is_spec_ready(rc.fallback)

    def check_configured_roles(self) -> list[RoleStatus]:
        statuses: list[RoleStatus] = []
        for role, rc in self.cfg.roles.items():
            statuses.append(
                RoleStatus(
                    role=role,
                    primary_model=rc.primary.model,
                    primary_ready=self.is_spec_ready(rc.primary),
                    fallback_model=rc.fallback.model if rc.fallback else None,
                    fallback_ready=self.is_spec_ready(rc.fallback),
                )
            )
        return statuses

    def _candidate_specs(self, role: str) -> list[ModelSpec]:
        """Return ordered ready ModelSpecs, adding intra-Gemini Flash fallback if Pro hits quota."""
        rc = self.get_role(role)
        specs: list[ModelSpec] = []
        if self.is_spec_ready(rc.primary):
            specs.append(rc.primary)
        if (
            self.is_spec_ready(rc.fallback)
            and rc.fallback is not None
            and (not specs or rc.fallback.model != specs[0].model)
        ):
            specs.append(rc.fallback)
        if (
            specs
            and specs[0].model == "gemini/gemini-2.5-pro"
            and all(s.model != "gemini/gemini-2.5-flash" for s in specs)
            and os.environ.get("GEMINI_API_KEY", "").strip()
        ):
            specs.append(
                ModelSpec(
                    model="gemini/gemini-2.5-flash",
                    temperature=specs[0].temperature,
                    max_tokens=specs[0].max_tokens,
                )
            )
        if not specs:
            provider = self._provider_from_model(rc.primary.model)
            if provider == "agy":
                raise RuntimeError(
                    f"Antigravity CLI (`agy`) is unavailable for role '{role}' "
                    f"(primary={rc.primary.model}). Check `which agy` or KANDLY_DISABLE_AGY."
                )
            env_name = _PROVIDER_ENV_MAP.get(provider, "API_KEY")
            raise RuntimeError(f"No API key configured for role '{role}' (expected {env_name})")
        return specs

    @staticmethod
    def _build_kwargs(spec: ModelSpec) -> dict[str, Any]:
        kwargs: dict[str, Any] = {"model": spec.model}
        if spec.api_base:
            kwargs["api_base"] = spec.api_base
        elif spec.model.startswith("nvidia_nim/"):
            kwargs["api_base"] = "https://integrate.api.nvidia.com/v1"
        if spec.model.startswith("nvidia_nim/") and os.environ.get("NVIDIA_API_KEY"):
            kwargs["api_key"] = os.environ["NVIDIA_API_KEY"]
        if spec.temperature is not None:
            kwargs["temperature"] = spec.temperature
        if spec.max_tokens is not None:
            kwargs["max_tokens"] = spec.max_tokens
        return kwargs

    def _run_with_resilience(self, role: str, fn: Callable[[ModelSpec], T]) -> T:
        candidates = self._candidate_specs(role)
        last_exc: Exception | None = None
        for spec in candidates:
            for attempt in range(len(_RETRY_DELAYS) + 1):
                try:
                    return fn(spec)
                except Exception as exc:
                    last_exc = exc
                    logger.warning(
                        "llm_call_failed",
                        role=role,
                        model=spec.model,
                        attempt=attempt + 1,
                        retryable=_is_retryable_error(exc),
                        error=str(exc),
                    )
                    if attempt < len(_RETRY_DELAYS) and _is_retryable_error(exc):
                        time.sleep(_RETRY_DELAYS[attempt])
                        continue
                    break
        assert last_exc is not None
        raise last_exc

    def complete_text(
        self,
        role: str,
        system_prompt: str,
        user_prompt: str,
        response_format_json: bool = False,
    ) -> str:
        """Execute a text completion using the active provider for `role`."""

        def _call(spec: ModelSpec) -> str:
            if spec.model.startswith("agy/"):
                model_id = parse_agy_model(spec.model)
                return run_agy_prompt(
                    model_id,
                    system_prompt,
                    user_prompt,
                    expect_json=response_format_json,
                )
            kwargs = self._build_kwargs(spec)
            if response_format_json:
                kwargs["response_format"] = {"type": "json_object"}
            resp = _get_litellm().completion(
                messages=[
                    {"role": "system", "content": system_prompt},
                    {"role": "user", "content": user_prompt},
                ],
                **kwargs,
            )
            return str(resp.choices[0].message.content or "")

        return self._run_with_resilience(role, _call)

    def complete_json(
        self,
        role: str,
        system_prompt: str,
        user_prompt: str,
    ) -> dict[str, Any]:
        """Execute a JSON completion and parse the returned object safely (retries once on malformed JSON)."""
        last_err: Exception | None = None
        for extra in ("", "\n\nCRITICAL: Return STRICT valid JSON. Escape every backslash as \\\\."):
            raw = self.complete_text(
                role,
                system_prompt + extra,
                user_prompt,
                response_format_json=True,
            )
            try:
                return parse_json_response(raw)
            except json.JSONDecodeError as exc:
                last_err = exc
        assert last_err is not None
        raise last_err

    def inspect_image_json(
        self,
        role: str,
        image_path: Path,
        system_prompt: str,
        user_prompt: str,
    ) -> dict[str, Any]:
        """Send an image to a multimodal or local ONNX math OCR role and parse structured JSON."""
        img_p = Path(image_path)
        b64: str | None = None

        def _call(spec: ModelSpec) -> dict[str, Any]:
            nonlocal b64
            if spec.model.startswith("local/onnx-math-ocr/"):
                _, model_id = parse_local_spec(spec.model)
                return get_local_registry().recognize_math(img_p, model_id=model_id)
            if spec.model.startswith("agy/"):
                model_id = parse_agy_model(spec.model)
                raw = run_agy_prompt(
                    model_id,
                    system_prompt,
                    user_prompt,
                    image_path=img_p,
                    expect_json=True,
                )
                return parse_json_response(raw)
            if b64 is None:
                b64 = base64.b64encode(img_p.read_bytes()).decode("ascii")
            kwargs = self._build_kwargs(spec)
            kwargs["response_format"] = {"type": "json_object"}
            resp = _get_litellm().completion(
                messages=[
                    {"role": "system", "content": system_prompt},
                    {
                        "role": "user",
                        "content": [
                            {"type": "text", "text": user_prompt},
                            {"type": "image_url", "image_url": {"url": f"data:image/png;base64,{b64}"}},
                        ],
                    },
                ],
                **kwargs,
            )
            return parse_json_response(str(resp.choices[0].message.content or "{}"))

        return self._run_with_resilience(role, _call)

    def transcribe_audio(
        self,
        audio_path: Path,
        glossary_terms: list[str] | None = None,
    ) -> str:
        """Transcribe student voice (supporting ES/EN code-switching) with technical glossary."""
        audio_p = Path(audio_path)
        glossary_hint = ", ".join(glossary_terms or [])

        def _call(spec: ModelSpec) -> str:
            if spec.model.startswith("local/mlx-whisper/"):
                _, model_id = parse_local_spec(spec.model)
                return get_local_registry().transcribe_audio(
                    audio_p,
                    glossary_terms=glossary_terms,
                    model_id=model_id,
                )
            if spec.model.startswith("groq/"):
                with audio_p.open("rb") as af:
                    resp = _get_litellm().transcription(
                        model=spec.model,
                        file=af,
                        prompt=f"Technical terms: {glossary_hint}" if glossary_hint else None,
                    )
                text_val = getattr(resp, "text", None) or (
                    resp.get("text", "") if isinstance(resp, dict) else ""
                )
                return str(text_val).strip()

            ext = audio_p.suffix.lstrip(".").lower() or "wav"
            mime = {
                "wav": "audio/wav",
                "mp3": "audio/mp3",
                "m4a": "audio/mp4",
                "mp4": "audio/mp4",
                "ogg": "audio/ogg",
                "webm": "audio/webm",
            }.get(ext, "audio/wav")
            b64 = base64.b64encode(audio_p.read_bytes()).decode("ascii")
            kwargs = self._build_kwargs(spec)
            resp = _get_litellm().completion(
                messages=[
                    {
                        "role": "user",
                        "content": [
                            {
                                "type": "text",
                                "text": (
                                    "Transcribe this student's spoken physics/math/CS answer verbatim. "
                                    "Preserve Spanish/English code-switching and mathematical terms. "
                                    f"Glossary hints: {glossary_hint}"
                                ),
                            },
                            {"type": "image_url", "image_url": {"url": f"data:{mime};base64,{b64}"}},
                        ],
                    }
                ],
                **kwargs,
            )
            return str(resp.choices[0].message.content or "").strip()

        return self._run_with_resilience("speech_to_text", _call)

    def embed_texts(
        self,
        texts: list[str],
        role: str = "embeddings",
        *,
        is_query: bool = False,
    ) -> list[list[float]]:
        """Generate vector embeddings via the configured embedding role."""
        if not texts:
            return []

        def _call(spec: ModelSpec) -> list[list[float]]:
            if spec.model.startswith("local/fastembed/"):
                _, model_id = parse_local_spec(spec.model)
                return get_local_registry().embed_texts(
                    texts,
                    model_id=model_id,
                    is_query=is_query,
                )
            kwargs: dict[str, Any] = {"model": spec.model, "input": texts}
            if spec.api_base:
                kwargs["api_base"] = spec.api_base
            if spec.dimensions is not None:
                kwargs["dimensions"] = spec.dimensions
            resp = _get_litellm().embedding(**kwargs)
            return [[float(x) for x in item["embedding"]] for item in resp.data]

        return self._run_with_resilience(role, _call)

    def embed_query(self, text: str, role: str = "embeddings") -> list[float]:
        """Generate a single query embedding (applying query prefix on E5 local models)."""
        clean = text.strip()
        if not clean:
            return []
        vecs = self.embed_texts([clean], role=role, is_query=True)
        return vecs[0] if vecs else []
