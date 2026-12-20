"""Headless Antigravity CLI (`agy --print`) adapter for Kandly LLM and vision roles.

Uses the official non-interactive `agy -p ... --output-format json` interface with
the user's existing authenticated session (zero API keys required).
"""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import tempfile
from pathlib import Path
from typing import Any

_FALLBACK_AGY_PATHS = (
    "/opt/homebrew/bin/agy",
    "/usr/local/bin/agy",
)


def resolve_agy_bin() -> str | None:
    """Locate the `agy` binary unless explicitly disabled via KANDLY_DISABLE_AGY."""
    if os.environ.get("KANDLY_DISABLE_AGY", "").strip().lower() in ("1", "true", "yes"):
        return None
    override = os.environ.get("KANDLY_AGY_BIN", "").strip()
    if override:
        return override if (os.path.isfile(override) and os.access(override, os.X_OK)) else None
    found = shutil.which("agy")
    if found:
        return found
    for candidate in _FALLBACK_AGY_PATHS:
        if os.path.isfile(candidate) and os.access(candidate, os.X_OK):
            return candidate
    return None


def is_agy_available() -> bool:
    """Return True when the `agy` CLI binary is available and not disabled."""
    return resolve_agy_bin() is not None


def parse_agy_model(model_spec: str) -> str:
    """Extract `<model_id>` from `'agy/<model_id>'`."""
    parts = model_spec.split("/", 1)
    if len(parts) != 2 or parts[0].strip() != "agy" or not parts[1].strip():
        raise ValueError(f"Invalid agy model spec: '{model_spec}'")
    return parts[1].strip()


def _parse_agy_envelope(stdout: str) -> dict[str, Any]:
    raw = (stdout or "").strip()
    if not raw:
        raise RuntimeError("agy CLI returned empty output")
    for line in reversed(raw.splitlines()):
        stripped = line.strip()
        if stripped.startswith("{") and stripped.endswith("}"):
            try:
                parsed = json.loads(stripped)
                if isinstance(parsed, dict):
                    return dict(parsed)
            except json.JSONDecodeError:
                continue
    start, end = raw.find("{"), raw.rfind("}")
    if start != -1 and end > start:
        parsed = json.loads(raw[start : end + 1])
        if isinstance(parsed, dict):
            return dict(parsed)
    raise RuntimeError(f"Could not parse JSON envelope from agy CLI: {raw[:240]}")


def run_agy_prompt(
    model_id: str,
    system_prompt: str,
    user_prompt: str,
    *,
    image_path: Path | None = None,
    expect_json: bool = False,
    timeout_seconds: int = 90,
) -> str:
    """Execute a single non-interactive turn via `agy --print` in an isolated temp dir."""
    agy_bin = resolve_agy_bin()
    if agy_bin is None:
        raise RuntimeError("Antigravity CLI (`agy`) is not installed or is disabled via KANDLY_DISABLE_AGY.")

    with tempfile.TemporaryDirectory(prefix="kandly_agy_") as td:
        tmp_dir = Path(td)
        cmd = [
            agy_bin,
            "-p",
            "",  # placeholder filled below
            "--model",
            model_id,
            "--output-format",
            "json",
            "--disable-slash-commands",
            "--no-server",
            "--print-timeout",
            f"{timeout_seconds}s",
        ]

        sections: list[str] = []
        if system_prompt.strip():
            sections.append(f"[SYSTEM INSTRUCTIONS]\n{system_prompt.strip()}")
        if image_path is not None:
            src = Path(image_path)
            if not src.is_file():
                raise FileNotFoundError(f"Image file not found for agy vision call: {src}")
            staged = tmp_dir / f"input{src.suffix or '.png'}"
            shutil.copy2(src, staged)
            cmd.extend(["--add-dir", str(tmp_dir)])
            sections.append(
                f"[IMAGE INPUT]\nRead the image at {staged} using your file reading tool before answering."
            )
        if user_prompt.strip():
            sections.append(f"[USER REQUEST]\n{user_prompt.strip()}")
        if expect_json:
            sections.append(
                "[OUTPUT FORMAT]\nReturn ONLY a single valid JSON object. No markdown fences, no prose."
            )

        cmd[2] = "\n\n".join(sections)

        try:
            proc = subprocess.run(
                cmd,
                cwd=str(tmp_dir),
                capture_output=True,
                text=True,
                timeout=timeout_seconds + 15,
                check=False,
            )
        except subprocess.TimeoutExpired as exc:
            raise RuntimeError(f"agy CLI timed out after {timeout_seconds}s ({model_id})") from exc

    if proc.returncode != 0:
        err = (proc.stderr or proc.stdout or "").strip()
        raise RuntimeError(f"agy CLI exited with code {proc.returncode} ({model_id}): {err[:300]}")

    envelope = _parse_agy_envelope(proc.stdout)
    status = str(envelope.get("status", "SUCCESS")).upper()
    if status != "SUCCESS":
        raise RuntimeError(f"agy CLI returned status={status} ({model_id}): {envelope.get('error') or ''}")

    return str(envelope.get("response") or "").strip()
