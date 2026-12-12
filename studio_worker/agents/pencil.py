"""Handwritten math recognition (Apple Pencil scratchpad -> clean LaTeX)."""

from __future__ import annotations

import tempfile
from pathlib import Path
from typing import Any

from studio_worker.agents.router import ModelRouter


def recognize_handwritten_math(
    image_source: Path | bytes,
    router: ModelRouter,
    context_hint: str = "",
) -> dict[str, Any]:
    """Convert handwritten math image (path or PNG bytes) into clean LaTeX via vision_realtime."""
    system_prompt = (
        "You transcribe handwritten physics, mathematics, and computer science expressions into clean LaTeX. "
        "Do NOT wrap the output in $ or $$ delimiters. Preserve Dirac notation (\\ket, \\bra), fractions, matrices, "
        "integrals, Greek symbols, and subscripts faithfully. "
        'Return ONLY valid JSON: {"latex": "...", "confidence": 0.95}'
    )
    hint = f" Topic hint: {context_hint}." if context_hint.strip() else ""
    user_prompt = f"Transcribe the handwritten mathematical expression accurately into clean LaTeX.{hint}"

    if isinstance(image_source, (bytes, bytearray)):
        with tempfile.NamedTemporaryFile(suffix=".png", delete=True) as tmp:
            tmp.write(image_source)
            tmp.flush()
            res = router.inspect_image_json("vision_realtime", Path(tmp.name), system_prompt, user_prompt)
    else:
        res = router.inspect_image_json("vision_realtime", Path(image_source), system_prompt, user_prompt)

    latex = str(res.get("latex", "")).strip().strip("$").strip()
    confidence = float(res.get("confidence", 0.9))
    return {
        "latex": latex,
        "display_latex": f"$${latex}$$" if latex else "",
        "confidence": confidence,
    }
