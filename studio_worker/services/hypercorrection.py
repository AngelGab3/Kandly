"""Automatic hypercorrection counterexample authoring (Metcalfe hypercorrection effect)."""

from __future__ import annotations

import json
import uuid
from datetime import date
from typing import Any

from studio_worker.adapters.llm_router import LlmPort
from studio_worker.adapters.vault_sqlite import VaultRepository
from studio_worker.config import AppConfig
from studio_worker.domain.fsrs import create_initial_fsrs_state
from studio_worker.services.pipeline import compile_card_graphic


def resolve_pending_hypercorrections(
    cfg: AppConfig,
    router: LlmPort,
    vault: VaultRepository,
    limit: int = 3,
) -> list[dict[str, Any]]:
    """Generate targeted hypothesis_breaker counterexample cards for high-confidence errors."""
    pending = vault.get_pending_hypercorrections()[:limit]
    created: list[dict[str, Any]] = []

    for item in pending:
        lang = str(item["language"])
        rubric_eval = item["rubric_evaluation"]
        detected_errors = rubric_eval.get("detected_errors", [])

        system_prompt = f"""You are an editorial pedagogical architect resolving a high-confidence misconception (Hypercorrection Effect).
The student answered with MAXIMUM confidence (3/3) and made a conceptual error.
Design a targeted `hypothesis_breaker` card with a side-by-side TikZ visual counterexample contrasting:
  (a) The broken assumption / invalid case the student fell into (in `orangeacc`)
  (b) The valid condition / rigorous structure (in `navyaccent`)

STRICT RULES:
1. MIRROR LANGUAGE: Write ALL text, rubric statements, and TikZ labels strictly in '{lang}' ({'English' if lang == 'en' else 'Spanish'}).
2. DISCIPLINARY TITLE ONLY: No meta-labels like "Correction" or "Review".
3. GRAPHIC ENGINE: Always emit `"graphic_engine": "tikz"` with a clean `\\begin{{tikzpicture}}...\\end{{tikzpicture}}` block using ONLY macros/styles from `study_graphics.sty` (`blackmain`, `orangeacc`, `creambg`, `orangebg`, `graymuted`, `navyaccent`, `vecmain`, `vecaux`, `axisline`, `dashedsym`, `\\ket`, `\\bra`, `\\braket`, `\\ketbra`, `\\Hilb`, `\\U`, `\\SO`, `\\R`, `\\C`, `\\Tr`, `\\ox`).
4. NO OVERLAPPING LABELS & VALID LATEX: Put `fill=creambg, inner sep=1.5pt` on labels near lines/boxes and use side-by-side scopes `xshift=-3.9cm` and `xshift=3.9cm`. Place panel titles `(a)` and `(b)` cleanly BELOW the axes (e.g. `at (0,-2.45)`), NEVER draw solid filled header rectangles over axes, and NEVER mix `\\ket{{\\psi_2}}` inside another equation's space. For node fonts use ONLY text-mode sizes (`\\scriptsize`, `\\footnotesize`, `\\small`), NEVER math-mode commands like `\\scriptscriptstyle`.
5. Return ONLY valid JSON (escape every LaTeX backslash inside JSON strings as \\\\):
{{
  "title": "100% disciplinary title in '{lang}'",
  "prompt_latex": "Sharp counterexample / broken-hypothesis prompt exposing the exact misconception",
  "formal_synthesis_latex": "Rigorous explanation of why the broken assumption fails and what holds instead",
  "atomic_rubric": {{
    "propositions": [
      {{"id": "p1", "statement": "Identifies the exact broken hypothesis or invalid claim", "required": true, "weight": 0.45}},
      {{"id": "p2", "statement": "States the valid mathematical/physical condition", "required": true, "weight": 0.35}},
      {{"id": "p3", "statement": "Gives a concrete counterexample or boundary case", "required": false, "weight": 0.20}}
    ],
    "common_misconception": "The student's exact error"
  }},
  "glossary_terms": ["key", "terms"],
  "graphic_engine": "tikz",
  "back_graphic_code": "\\\\begin{{tikzpicture}}...\\\\end{{tikzpicture}}"
}}"""

        user_prompt = json.dumps(
            {
                "original_card_title": item["card_title"],
                "subject_area": item["subject_area"],
                "language": lang,
                "original_prompt": item["prompt_latex"],
                "original_formal_synthesis": item["formal_synthesis_latex"],
                "student_wrong_answer": item["transcript_text"] or item["scratchpad_latex"],
                "detected_errors": detected_errors,
            },
            ensure_ascii=False,
        )

        payload = router.complete_json("pedagogical_architect", system_prompt, user_prompt)

        new_card_id = str(uuid.uuid4())
        card_dir = cfg.paths.vault_dir / "graphics" / "cards" / new_card_id
        engine = str(payload.get("graphic_engine", "tikz"))
        if engine not in ("tikz", "matplotlib"):
            engine = "tikz"

        back_code = str(payload.get("back_graphic_code") or "")
        back_svg = back_png = None
        saved_source = ""
        if back_code.strip():
            back_svg, back_png, saved_source = compile_card_graphic(
                back_code, engine, card_dir, "back", cfg, router
            )

        card_record = {
            "id": new_card_id,
            "concept_id": item["concept_id"],
            "bridge_concept_id": None,
            "archetype": "hypothesis_breaker",
            "language": lang,
            "title": payload["title"],
            "prompt_latex": payload["prompt_latex"],
            "formal_synthesis_latex": payload["formal_synthesis_latex"],
            "atomic_rubric": payload["atomic_rubric"],
            "glossary_terms": payload.get("glossary_terms") or item.get("glossary_terms", []),
            "front_svg_path": None,
            "front_png_path": None,
            "back_svg_path": back_svg,
            "back_png_path": back_png,
            "graphic_engine": engine if back_svg else None,
            "graphic_source_code": saved_source,
            "status": "active",
            "scheduled_release_date": date.today().isoformat(),
        }
        vault.insert_card(card_record, create_initial_fsrs_state())
        vault.write_card_markdown(card_record)
        vault.mark_hypercorrection_resolved(str(item["review_log_id"]))

        created.append(
            {
                "resolved_review_log_id": item["review_log_id"],
                "source_card_id": item["card_id"],
                "new_card_id": new_card_id,
                "title": card_record["title"],
                "back_svg_path": back_svg,
                "back_png_path": back_png,
            }
        )

    return created
