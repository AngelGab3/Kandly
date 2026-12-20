"""M1 8 GB RAM-safe lazy-loaded local micro-models (embeddings, ONNX math OCR, MLX Whisper)."""

from __future__ import annotations

import contextlib
import gc
import importlib.util
import io
import json
import os
import resource
import shutil
import subprocess
import sys
import tempfile
import threading
import time
import wave
from collections.abc import Iterable
from pathlib import Path
from typing import Any

import numpy as np
import structlog
from PIL import Image, ImageOps

logger = structlog.get_logger(__name__)

DEFAULT_EMBEDDING_MODEL = "intfloat/multilingual-e5-small"
DEFAULT_MATH_OCR_MODEL = "breezedeus/pix2text-mfr-1.5"
DEFAULT_WHISPER_MODEL = "mlx-community/whisper-large-v3-turbo-q4"
DEFAULT_IDLE_TTL_SECONDS = 240.0

_SPEC_MODULES: dict[str, tuple[str, ...]] = {
    "fastembed": ("fastembed",),
    "onnx-math-ocr": ("onnxruntime", "tokenizers", "huggingface_hub"),
    "mlx-whisper": ("mlx_whisper", "mlx"),
}


def parse_local_spec(model_name: str) -> tuple[str, str]:
    """Split 'local/<backend>/<model_id>' into (backend, model_id)."""
    parts = model_name.split("/", 2)
    if len(parts) < 3 or parts[0] != "local":
        raise ValueError(f"Invalid local model spec: '{model_name}'")
    return parts[1].strip(), parts[2].strip()


def _read_ttl_seconds() -> float:
    raw = os.environ.get("KANDLY_LOCAL_MODEL_TTL_SECONDS", "").strip()
    if not raw:
        return DEFAULT_IDLE_TTL_SECONDS
    try:
        return float(raw)
    except ValueError:
        return DEFAULT_IDLE_TTL_SECONDS


def _exclusive_mode() -> bool:
    return os.environ.get("KANDLY_EXCLUSIVE_MODELS", "").strip().lower() in (
        "1",
        "true",
        "yes",
    )


def get_process_rss_mb() -> float:
    """Return live resident set size (RSS) of the current process in MiB."""
    try:
        proc = subprocess.run(
            ["ps", "-o", "rss=", "-p", str(os.getpid())],
            capture_output=True,
            text=True,
            timeout=1.5,
            check=False,
        )
        if proc.returncode == 0:
            raw = proc.stdout.strip()
            if raw:
                return round(float(raw) / 1024.0, 1)
    except Exception:
        pass
    ru_maxrss = float(resource.getrusage(resource.RUSAGE_SELF).ru_maxrss)
    if sys.platform == "darwin":
        return round(ru_maxrss / (1024.0 * 1024.0), 1)
    return round(ru_maxrss / 1024.0, 1)


def _prepare_e5_texts(texts: list[str], model_id: str, *, is_query: bool) -> list[str]:
    """Apply E5 query:/passage: prefixes idempotently when using an E5 embedding model."""
    if "e5" not in model_id.lower():
        return texts
    prefix = "query: " if is_query else "passage: "
    prepared: list[str] = []
    for raw in texts:
        stripped = raw.strip()
        low = stripped.lower()
        if low.startswith("query:") or low.startswith("passage:"):
            prepared.append(stripped)
        else:
            prepared.append(f"{prefix}{stripped}")
    return prepared


def preprocess_math_image(
    image_source: Path | bytes,
    *,
    target_size: int = 384,
) -> np.ndarray:
    """Normalize a handwritten/rendered formula image into (1, 3, target_size, target_size) float32.

    Handles transparent PNGs (including light ink on transparent background), dark-mode canvases
    (e.g. Tinta Oscura), tight autocrop with clean margin, and extreme aspect ratios.
    """
    if isinstance(image_source, (bytes, bytearray)):
        with Image.open(io.BytesIO(bytes(image_source))) as raw_img:
            img = raw_img.copy()
    else:
        with Image.open(Path(image_source)) as raw_img:
            img = raw_img.copy()

    if img.mode in ("RGBA", "LA") or (img.mode == "P" and "transparency" in img.info):
        rgba = img.convert("RGBA")
        arr = np.asarray(rgba, dtype=np.uint8)
        alpha = arr[:, :, 3]
        opaque_mask = alpha > 32
        if np.any(opaque_mask):
            # If the visible ink itself is light (e.g. white/cream stroke on transparent),
            # composite onto black so dark-mode detection flips it cleanly to dark-on-white.
            rgb_opaque = arr[:, :, :3][opaque_mask].astype(np.float32)
            lum = 0.299 * rgb_opaque[:, 0] + 0.587 * rgb_opaque[:, 1] + 0.114 * rgb_opaque[:, 2]
            has_transparency = bool(np.any(alpha < 220))
            bg_color = (0, 0, 0, 255) if (has_transparency and float(np.median(lum)) > 140.0) else (255, 255, 255, 255)
        else:
            bg_color = (255, 255, 255, 255)
        canvas = Image.new("RGBA", rgba.size, bg_color)
        canvas.alpha_composite(rgba)
        gray_img = canvas.convert("L")
    else:
        gray_img = img.convert("L")

    gray = np.asarray(gray_img, dtype=np.uint8)
    h, w = gray.shape
    if h == 0 or w == 0:
        raise ValueError("Input math image is empty.")

    # Detect dark-mode background from border pixels (fallback to 80th percentile).
    top = gray[0, :]
    bottom = gray[-1, :]
    left = gray[:, 0]
    right = gray[:, -1]
    border = np.concatenate([top, bottom, left, right])
    bg_estimate = float(np.median(border)) if border.size > 0 else float(np.percentile(gray, 80))
    if bg_estimate < 128.0:
        gray_img = ImageOps.invert(gray_img)
        gray = np.asarray(gray_img, dtype=np.uint8)

    # Tight autocrop around ink pixels with proportional margin onto pure white.
    ink_mask = gray < 235
    if np.any(ink_mask):
        ys, xs = np.where(ink_mask)
        y0, y1 = int(ys.min()), int(ys.max()) + 1
        x0, x1 = int(xs.min()), int(xs.max()) + 1
        crop = gray_img.crop((x0, y0, x1, y1))
        cw, ch = crop.size
        pad = max(12, int(0.08 * max(cw, ch)))
        padded = Image.new("L", (cw + 2 * pad, ch + 2 * pad), 255)
        padded.paste(crop, (pad, pad))
        work = padded
    else:
        work = gray_img

    # Gently pad extreme aspect ratios (> 4:1) to prevent crushing tall/wide symbols.
    ww, wh = work.size
    if max(ww, wh) > 4 * max(1, min(ww, wh)):
        if ww > wh:
            new_h = max(wh, ww // 4)
            box = Image.new("L", (ww, new_h), 255)
            box.paste(work, (0, (new_h - wh) // 2))
            work = box
        else:
            new_w = max(ww, wh // 4)
            box = Image.new("L", (new_w, wh), 255)
            box.paste(work, ((new_w - ww) // 2, 0))
            work = box

    resized = work.convert("RGB").resize((target_size, target_size), Image.Resampling.BICUBIC)
    tensor = np.asarray(resized, dtype=np.float32) / 255.0
    tensor = (tensor - 0.5) / 0.5
    tensor = np.transpose(tensor, (2, 0, 1))
    return np.expand_dims(tensor, axis=0).astype(np.float32)


def _softmax_prob_at(logits_1d: np.ndarray, token_id: int) -> float:
    shifted = logits_1d.astype(np.float64) - float(np.max(logits_1d))
    exp = np.exp(shifted)
    denom = float(np.sum(exp))
    if denom <= 0.0:
        return 0.0
    return float(exp[token_id] / denom)


def _clean_latex_output(raw: str) -> str:
    text = raw.strip()
    while text.startswith("$$") and text.endswith("$$") and len(text) >= 4:
        text = text[2:-2].strip()
    while text.startswith("$") and text.endswith("$") and len(text) >= 2:
        text = text[1:-1].strip()
    text = " ".join(text.split())
    return text


def _clear_mlx_cache() -> None:
    """Release MLX unified memory cache and Whisper's cached ModelHolder if imported."""
    transcribe_mod = sys.modules.get("mlx_whisper.transcribe")
    if transcribe_mod is not None:
        holder = getattr(transcribe_mod, "ModelHolder", None)
        if holder is not None:
            holder.model = None
            holder.model_path = None

    gc.collect()

    mx = sys.modules.get("mlx.core")
    if mx is not None:
        clear_fn = getattr(mx, "clear_cache", None)
        if callable(clear_fn):
            with contextlib.suppress(Exception):
                clear_fn()
        else:
            metal = getattr(mx, "metal", None)
            metal_clear = getattr(metal, "clear_cache", None) if metal is not None else None
            if callable(metal_clear):
                with contextlib.suppress(Exception):
                    metal_clear()


def _ensure_e5_small_registered(model_id: str) -> None:
    """Register intfloat/multilingual-e5-small (INT8 ONNX, 118 MB) in fastembed if needed."""
    if model_id != DEFAULT_EMBEDDING_MODEL:
        return
    from fastembed import TextEmbedding
    from fastembed.common.model_description import ModelSource, PoolingType

    try:
        TextEmbedding.add_custom_model(
            model=DEFAULT_EMBEDDING_MODEL,
            pooling=PoolingType.MEAN,
            normalization=True,
            sources=ModelSource(hf="Xenova/multilingual-e5-small"),
            dim=384,
            model_file="onnx/model_quantized.onnx",
            description="Multilingual E5-small (INT8 ONNX, 384d, ~100 languages)",
            size_in_gb=0.12,
        )
    except ValueError:
        # Already registered in this Python process (e.g. after TTL unload/reload).
        return


def _read_pcm16_wav(wav_path: Path) -> np.ndarray | None:
    """Read a 16 kHz mono 16-bit PCM WAV file into float32 samples in [-1.0, 1.0]."""
    try:
        with wave.open(str(wav_path), "rb") as wf:
            if wf.getnchannels() != 1 or wf.getsampwidth() != 2 or wf.getframerate() != 16000:
                return None
            frames = wf.readframes(wf.getnframes())
    except Exception:
        return None
    if not frames:
        return np.zeros((0,), dtype=np.float32)
    return np.frombuffer(frames, dtype=np.int16).astype(np.float32) / 32768.0


def _load_audio_16k_mono(audio_path: Path) -> np.ndarray | str:
    """Decode audio via stdlib wave or macOS afconvert to avoid hard dependency on Homebrew ffmpeg."""
    if audio_path.suffix.lower() == ".wav":
        pcm = _read_pcm16_wav(audio_path)
        if pcm is not None:
            return pcm

    afconvert = shutil.which("afconvert")
    if afconvert:
        with tempfile.NamedTemporaryFile(suffix=".wav", delete=True) as tmp:
            tmp_wav = Path(tmp.name)
            proc = subprocess.run(
                [afconvert, "-f", "WAVE", "-d", "LEI16@16000", "-c", "1", str(audio_path), str(tmp_wav)],
                check=False,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            if proc.returncode == 0:
                pcm = _read_pcm16_wav(tmp_wav)
                if pcm is not None:
                    return pcm

    return str(audio_path)


class LocalEmbeddingEngine:
    """Lazy-loaded FastEmbed text embedding backend (default: multilingual-e5-small, 384d)."""

    def __init__(self, model_id: str = DEFAULT_EMBEDDING_MODEL) -> None:
        self.model_id = model_id
        self._model: Any | None = None

    @property
    def is_loaded(self) -> bool:
        return self._model is not None

    def _ensure_loaded(self) -> Any:
        if self._model is None:
            from fastembed import TextEmbedding

            _ensure_e5_small_registered(self.model_id)
            threads = min(4, os.cpu_count() or 2)
            logger.info("local_embedding_loading", model=self.model_id, threads=threads)
            self._model = TextEmbedding(model_name=self.model_id, threads=threads)
        return self._model

    def embed(self, texts: list[str], *, is_query: bool = False) -> list[list[float]]:
        if not texts:
            return []
        prepared = _prepare_e5_texts(texts, self.model_id, is_query=is_query)
        model = self._ensure_loaded()
        vectors = model.embed(prepared)
        return [[float(v) for v in vec] for vec in vectors]

    def unload(self) -> None:
        self._model = None


class LocalMathOcrEngine:
    """Pure ONNX math formula OCR backend (default: breezedeus/pix2text-mfr-1.5, zero PyTorch)."""

    def __init__(self, model_id: str = DEFAULT_MATH_OCR_MODEL) -> None:
        self.model_id = model_id
        self._encoder: Any | None = None
        self._decoder: Any | None = None
        self._tokenizer: Any | None = None
        self._encoder_input_name: str = "pixel_values"
        self._decoder_input_ids_name: str = "input_ids"
        self._decoder_enc_name: str = "encoder_hidden_states"
        self._bos_token_id: int = 1
        self._eos_token_id: int = 2
        self._target_size: int = 384

    @property
    def is_loaded(self) -> bool:
        return self._encoder is not None and self._decoder is not None

    def _ensure_loaded(self) -> None:
        if self._encoder is not None and self._decoder is not None and self._tokenizer is not None:
            return

        import onnxruntime as ort
        from huggingface_hub import hf_hub_download
        from tokenizers import Tokenizer

        logger.info("local_math_ocr_loading", model=self.model_id)
        enc_path = hf_hub_download(repo_id=self.model_id, filename="encoder_model.onnx")
        dec_path = hf_hub_download(repo_id=self.model_id, filename="decoder_model.onnx")
        tok_path = hf_hub_download(repo_id=self.model_id, filename="tokenizer.json")
        gen_path = hf_hub_download(repo_id=self.model_id, filename="generation_config.json")

        try:
            gen_cfg = json.loads(Path(gen_path).read_text(encoding="utf-8"))
            self._bos_token_id = int(
                gen_cfg.get("decoder_start_token_id") or gen_cfg.get("bos_token_id") or 1
            )
            self._eos_token_id = int(gen_cfg.get("eos_token_id") or 2)
        except Exception:
            self._bos_token_id = 1
            self._eos_token_id = 2

        opts = ort.SessionOptions()
        opts.intra_op_num_threads = min(4, os.cpu_count() or 2)
        opts.inter_op_num_threads = 1
        opts.graph_optimization_level = ort.GraphOptimizationLevel.ORT_ENABLE_ALL

        encoder = ort.InferenceSession(enc_path, sess_options=opts, providers=["CPUExecutionProvider"])
        decoder = ort.InferenceSession(dec_path, sess_options=opts, providers=["CPUExecutionProvider"])
        tokenizer = Tokenizer.from_file(tok_path)

        enc_inputs = [inp.name for inp in encoder.get_inputs()]
        if enc_inputs:
            self._encoder_input_name = enc_inputs[0]

        dec_inputs = [inp.name for inp in decoder.get_inputs()]
        for name in dec_inputs:
            low = name.lower()
            if "input_ids" in low:
                self._decoder_input_ids_name = name
            elif "encoder" in low:
                self._decoder_enc_name = name

        self._encoder = encoder
        self._decoder = decoder
        self._tokenizer = tokenizer

    def recognize(
        self,
        image_source: Path | bytes,
        *,
        max_new_tokens: int = 256,
    ) -> dict[str, Any]:
        self._ensure_loaded()
        assert self._encoder is not None
        assert self._decoder is not None
        assert self._tokenizer is not None

        pixel_values = preprocess_math_image(image_source, target_size=self._target_size)
        enc_out = self._encoder.run(None, {self._encoder_input_name: pixel_values})
        encoder_hidden_states = enc_out[0]

        generated: list[int] = [self._bos_token_id]
        probs: list[float] = []

        dec_input_names = {inp.name for inp in self._decoder.get_inputs()}
        for _ in range(max_new_tokens):
            input_ids = np.asarray([generated], dtype=np.int64)
            feed: dict[str, Any] = {
                self._decoder_input_ids_name: input_ids,
                self._decoder_enc_name: encoder_hidden_states,
            }
            if "attention_mask" in dec_input_names:
                feed["attention_mask"] = np.ones_like(input_ids, dtype=np.int64)
            if "encoder_attention_mask" in dec_input_names:
                feed["encoder_attention_mask"] = np.ones(
                    encoder_hidden_states.shape[:2], dtype=np.int64
                )

            logits = self._decoder.run(None, feed)[0]
            step_logits = logits[0, -1, :]
            next_id = int(np.argmax(step_logits))
            if next_id == self._eos_token_id:
                break
            probs.append(_softmax_prob_at(step_logits, next_id))
            generated.append(next_id)

        decoded = str(self._tokenizer.decode(generated, skip_special_tokens=True))
        latex = _clean_latex_output(decoded)
        confidence = float(sum(probs) / len(probs)) if probs else 0.0
        confidence = max(0.0, min(1.0, confidence))
        return {"latex": latex, "confidence": round(confidence, 4)}

    def unload(self) -> None:
        self._encoder = None
        self._decoder = None
        self._tokenizer = None


class LocalWhisperEngine:
    """Lazy-loaded Apple Silicon MLX Whisper backend (default: whisper-large-v3-turbo-q4)."""

    def __init__(self, model_id: str = DEFAULT_WHISPER_MODEL) -> None:
        self.model_id = model_id
        self._loaded: bool = False

    @property
    def is_loaded(self) -> bool:
        return self._loaded

    def transcribe(
        self,
        audio_path: Path,
        glossary_terms: list[str] | None = None,
    ) -> str:
        import mlx_whisper

        clean_terms = [t.strip() for t in (glossary_terms or []) if t and t.strip()]
        prompt = f"Términos técnicos: {', '.join(clean_terms)}" if clean_terms else None
        logger.info("local_whisper_transcribe", model=self.model_id, has_glossary=bool(prompt))
        audio_input = _load_audio_16k_mono(audio_path)
        self._loaded = True
        result = mlx_whisper.transcribe(
            audio_input,
            path_or_hf_repo=self.model_id,
            initial_prompt=prompt,
            condition_on_previous_text=False,
        )
        text = result.get("text", "") if isinstance(result, dict) else ""
        return str(text).strip()

    def unload(self) -> None:
        self._loaded = False
        _clear_mlx_cache()


class LocalModelRegistry:
    """Coordinates lazy loading, serialized heavy inference, and idle TTL eviction for M1 8 GB."""

    def __init__(self, ttl_seconds: float | None = None) -> None:
        self._ttl_seconds = _read_ttl_seconds() if ttl_seconds is None else float(ttl_seconds)
        self._state_lock = threading.Lock()
        self._heavy_lock = threading.Lock()
        self._timer: threading.Timer | None = None

        self._embeddings: LocalEmbeddingEngine | None = None
        self._math_ocr: LocalMathOcrEngine | None = None
        self._whisper: LocalWhisperEngine | None = None
        self._last_used: dict[str, float] = {}
        self._in_flight: dict[str, int] = {
            "embeddings": 0,
            "math_ocr": 0,
            "whisper": 0,
        }

    @property
    def ttl_seconds(self) -> float:
        return self._ttl_seconds

    @staticmethod
    def is_spec_available(model_spec: str) -> bool:
        """Lightweight availability check using importlib.util.find_spec without heavy imports."""
        try:
            backend, _ = parse_local_spec(model_spec)
        except ValueError:
            return False
        modules = _SPEC_MODULES.get(backend)
        if not modules:
            return False
        return all(importlib.util.find_spec(mod) is not None for mod in modules)

    def _schedule_eviction_locked(self) -> None:
        if self._ttl_seconds <= 0:
            return
        if self._timer is not None:
            self._timer.cancel()
            self._timer = None
        if not self._last_used:
            return
        timer = threading.Timer(self._ttl_seconds, self._on_timer)
        timer.daemon = True
        timer.start()
        self._timer = timer

    def _on_timer(self) -> None:
        self.evict_idle()

    def _touch_locked(self, slot: str, now: float | None = None) -> None:
        self._last_used[slot] = time.monotonic() if now is None else now
        self._schedule_eviction_locked()

    def _unload_slots_locked(self, slots: Iterable[str]) -> list[str]:
        unloaded: list[str] = []
        for slot in slots:
            if self._in_flight.get(slot, 0) > 0:
                continue
            if slot == "embeddings" and self._embeddings is not None:
                self._embeddings.unload()
                self._embeddings = None
                self._last_used.pop(slot, None)
                unloaded.append(slot)
            elif slot == "math_ocr" and self._math_ocr is not None:
                self._math_ocr.unload()
                self._math_ocr = None
                self._last_used.pop(slot, None)
                unloaded.append(slot)
            elif slot == "whisper" and self._whisper is not None:
                self._whisper.unload()
                self._whisper = None
                self._last_used.pop(slot, None)
                unloaded.append(slot)
        if unloaded:
            self._schedule_eviction_locked()
        return unloaded

    def _release_memory(self, unloaded: list[str], *, reason: str) -> None:
        if not unloaded:
            return
        gc.collect()
        _clear_mlx_cache()
        logger.info(reason, slots=unloaded)

    def embed_texts(
        self,
        texts: list[str],
        *,
        model_id: str = DEFAULT_EMBEDDING_MODEL,
        is_query: bool = False,
    ) -> list[list[float]]:
        if not texts:
            return []
        exclusive = _exclusive_mode()
        with self._state_lock:
            need_heavy = self._whisper is not None or exclusive
        if need_heavy:
            with self._heavy_lock:
                with self._state_lock:
                    to_evict = ("whisper", "math_ocr") if exclusive else ("whisper",)
                    evicted = self._unload_slots_locked(to_evict)
                    if self._embeddings is None or self._embeddings.model_id != model_id:
                        self._embeddings = LocalEmbeddingEngine(model_id=model_id)
                    engine = self._embeddings
                    self._in_flight["embeddings"] += 1
                    self._touch_locked("embeddings")
                self._release_memory(evicted, reason="local_models_preempted")
                try:
                    return engine.embed(texts, is_query=is_query)
                finally:
                    with self._state_lock:
                        self._in_flight["embeddings"] = max(0, self._in_flight["embeddings"] - 1)
                        self._touch_locked("embeddings")

        with self._state_lock:
            if self._embeddings is None or self._embeddings.model_id != model_id:
                self._embeddings = LocalEmbeddingEngine(model_id=model_id)
            engine = self._embeddings
            self._in_flight["embeddings"] += 1
            self._touch_locked("embeddings")
        try:
            return engine.embed(texts, is_query=is_query)
        finally:
            with self._state_lock:
                self._in_flight["embeddings"] = max(0, self._in_flight["embeddings"] - 1)
                self._touch_locked("embeddings")

    def recognize_math(
        self,
        image_source: Path | bytes,
        *,
        model_id: str = DEFAULT_MATH_OCR_MODEL,
    ) -> dict[str, Any]:
        exclusive = _exclusive_mode()
        with self._heavy_lock:
            with self._state_lock:
                to_evict = ("whisper", "embeddings") if exclusive else ("whisper",)
                evicted = self._unload_slots_locked(to_evict)
                if self._math_ocr is None or self._math_ocr.model_id != model_id:
                    self._math_ocr = LocalMathOcrEngine(model_id=model_id)
                engine = self._math_ocr
                self._in_flight["math_ocr"] += 1
                self._touch_locked("math_ocr")
            self._release_memory(evicted, reason="local_models_preempted")
            try:
                return engine.recognize(image_source)
            finally:
                with self._state_lock:
                    self._in_flight["math_ocr"] = max(0, self._in_flight["math_ocr"] - 1)
                    self._touch_locked("math_ocr")

    def transcribe_audio(
        self,
        audio_path: Path,
        glossary_terms: list[str] | None = None,
        *,
        model_id: str = DEFAULT_WHISPER_MODEL,
    ) -> str:
        with self._heavy_lock:
            with self._state_lock:
                # Whisper (MLX ~1 GB unified) is always exclusive on M1 8 GB.
                evicted = self._unload_slots_locked(("math_ocr", "embeddings"))
                if self._whisper is None or self._whisper.model_id != model_id:
                    self._whisper = LocalWhisperEngine(model_id=model_id)
                engine = self._whisper
                self._in_flight["whisper"] += 1
                self._touch_locked("whisper")
            self._release_memory(evicted, reason="local_models_preempted")
            try:
                return engine.transcribe(audio_path, glossary_terms=glossary_terms)
            finally:
                with self._state_lock:
                    self._in_flight["whisper"] = max(0, self._in_flight["whisper"] - 1)
                    self._touch_locked("whisper")

    def evict_idle(self, now: float | None = None) -> list[str]:
        """Unload any local models idle for at least ttl_seconds (skipping in-flight slots)."""
        if self._ttl_seconds <= 0:
            return []
        ts = time.monotonic() if now is None else now
        candidates: list[str] = []
        with self._state_lock:
            for slot in ("embeddings", "math_ocr", "whisper"):
                last = self._last_used.get(slot)
                if last is None or (ts - last) < self._ttl_seconds:
                    continue
                if self._in_flight.get(slot, 0) > 0:
                    continue
                candidates.append(slot)
            evicted = self._unload_slots_locked(candidates)
            self._schedule_eviction_locked()
        self._release_memory(evicted, reason="local_models_evicted")
        return evicted

    def unload_slot(self, slot: str) -> list[str]:
        """Immediately unload a specific slot ('embeddings', 'math_ocr', 'whisper') or 'all'."""
        if slot == "all":
            return self.unload_all()
        if slot not in ("embeddings", "math_ocr", "whisper"):
            raise ValueError(f"Unknown local model slot: '{slot}'")
        with self._state_lock:
            unloaded = self._unload_slots_locked((slot,))
        self._release_memory(unloaded, reason="local_models_unloaded")
        return unloaded

    def unload_all(self) -> list[str]:
        """Immediately unload all idle local models and release cached memory."""
        with self._state_lock:
            unloaded = self._unload_slots_locked(("embeddings", "math_ocr", "whisper"))
            if not any(self._in_flight.values()) and self._timer is not None:
                self._timer.cancel()
                self._timer = None
                self._last_used.clear()
        self._release_memory(unloaded, reason="local_models_unloaded")
        return unloaded

    def status(self) -> dict[str, Any]:
        now = time.monotonic()
        with self._state_lock:
            slots_raw: dict[str, Any] = {
                "embeddings": self._embeddings,
                "math_ocr": self._math_ocr,
                "whisper": self._whisper,
            }
            payload: dict[str, Any] = {
                "ttl_seconds": self._ttl_seconds,
                "rss_mb": get_process_rss_mb(),
            }
            loaded_slots: list[str] = []
            in_flight_slots: list[str] = []
            for name, eng in slots_raw.items():
                is_loaded = eng is not None and eng.is_loaded
                in_flight = self._in_flight.get(name, 0) > 0
                last_used = self._last_used.get(name)
                idle_seconds = round(max(0.0, now - last_used), 1) if (is_loaded and last_used is not None) else None
                if is_loaded:
                    loaded_slots.append(name)
                if in_flight:
                    in_flight_slots.append(name)
                payload[name] = {
                    "loaded": is_loaded,
                    "model_id": eng.model_id if eng is not None else None,
                    "last_used": last_used,
                    "idle_seconds": idle_seconds,
                    "in_flight": in_flight,
                }
            payload["loaded_slots"] = loaded_slots
            payload["in_flight_slots"] = in_flight_slots
            return payload


_DEFAULT_REGISTRY: LocalModelRegistry | None = None
_REGISTRY_LOCK = threading.Lock()


def get_local_registry() -> LocalModelRegistry:
    """Return the process-wide singleton LocalModelRegistry."""
    global _DEFAULT_REGISTRY
    if _DEFAULT_REGISTRY is None:
        with _REGISTRY_LOCK:
            if _DEFAULT_REGISTRY is None:
                _DEFAULT_REGISTRY = LocalModelRegistry()
    return _DEFAULT_REGISTRY
