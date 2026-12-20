"""Handwritten math recognition (Apple Pencil scratchpad -> clean LaTeX)."""

from __future__ import annotations

import tempfile
from pathlib import Path
from typing import Any

from studio_worker.adapters.llm_router import LlmPort


def _is_role_ready(router: LlmPort, role: str) -> bool:
    try:
        return bool(router.has_ready_model(role))
    except KeyError:
        return False


def recognize_handwritten_math(
    image_source: Path | bytes,
    router: LlmPort,
    context_hint: str = "",
) -> dict[str, Any]:
    """Convert handwritten math image (path or PNG bytes) into clean LaTeX via math_ocr or vision_realtime."""
    system_prompt = (
        "You transcribe handwritten physics, mathematics, and computer science expressions into clean LaTeX. "
        "Do NOT wrap the output in $ or $$ delimiters. Preserve Dirac notation (\\ket, \\bra), fractions, matrices, "
        "integrals, Greek symbols, and subscripts faithfully. "
        'Return ONLY valid JSON: {"latex": "...", "confidence": 0.95}'
    )
    hint = f" Topic hint: {context_hint}." if context_hint.strip() else ""
    user_prompt = f"Transcribe the handwritten mathematical expression accurately into clean LaTeX.{hint}"

    use_math_ocr = _is_role_ready(router, "math_ocr")
    primary_role = "math_ocr" if use_math_ocr else "vision_realtime"

    def _invoke(img_path: Path) -> dict[str, Any]:
        try:
            return router.inspect_image_json(primary_role, img_path, system_prompt, user_prompt)
        except Exception:
            if primary_role == "math_ocr" and _is_role_ready(router, "vision_realtime"):
                return router.inspect_image_json("vision_realtime", img_path, system_prompt, user_prompt)
            raise

    if isinstance(image_source, (bytes, bytearray)):
        with tempfile.NamedTemporaryFile(suffix=".png", delete=True) as tmp:
            tmp.write(image_source)
            tmp.flush()
            res = _invoke(Path(tmp.name))
    else:
        res = _invoke(Path(image_source))

    latex = str(res.get("latex", "")).strip().strip("$").strip()
    confidence = float(res.get("confidence", 0.9))
    return {
        "latex": latex,
        "display_latex": f"$${latex}$$" if latex else "",
        "confidence": confidence,
    }
