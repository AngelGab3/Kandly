"""Bilingual socratic answer evaluator with atomic rubric scoring & hypercorrection."""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any

from studio_worker.agents.router import ModelRouter
from studio_worker.db.local_vault import LocalVault
from studio_worker.pedagogy.fsrs_scheduler import apply_fsrs_review


def evaluate_answer(
    card: dict[str, Any],
    confidence_level: int,
    attempt_count: int,
    router: ModelRouter,
    vault: LocalVault,
    student_text: str = "",
    scratchpad_latex: str = "",
    audio_path: Path | None = None,
    prior_socratic_question: str | None = None,
    desired_retention: float = 0.90,
) -> dict[str, Any]:
    """Evaluate student answer (voice, text, scratchpad LaTeX) against atomic_rubric."""
    if confidence_level not in (1, 2, 3):
        raise ValueError("confidence_level must be 1, 2, or 3")
    if attempt_count not in (1, 2):
        raise ValueError("attempt_count must be 1 or 2")

    transcript = student_text.strip()
    if audio_path is not None:
        spoken = router.transcribe_audio(audio_path, card.get("glossary_terms", []))
        transcript = f"{transcript}\n{spoken}".strip() if transcript else spoken

    if not transcript and not scratchpad_latex.strip():
        raise ValueError("Provide at least text, audio, or scratchpad LaTeX to evaluate.")

    system_prompt = """You are a rigorous yet encouraging bilingual (Spanish/English) socratic evaluator for Physics, Mathematics, and Computer Science.
RULES:
1. BILINGUAL FLEXIBILITY: Accept answers in Spanish, English, or mixed Spanish/English code-switching with ZERO language penalty, regardless of the card's language.
2. EVALUATE BY PROPOSITION: Score each proposition in atomic_rubric individually as "covered", "partial", or "missing", and detect any mathematical/physical falsehood (e.g. confusing O(n) with SO(n), missing unitarity, wrong sign/quantifier).
3. MAX 1 SOCRATIC FOLLOWUP:
   - If attempt_count == 1 AND at least one `required: true` proposition is missing/partial OR there is a subtle misconception, set `status` to "socratic_followup" and ask ONE sharp boundary question (in the student's response language) to help them retrieve the missing piece WITHOUT giving away the answer.
   - If all required propositions are covered cleanly without falsehoods, OR if attempt_count == 2, set `status` to "completed".
4. RATING SUGGESTION (when completed):
   - 1 (Again): core required propositions missing or serious mathematical falsehood.
   - 2 (Hard): required propositions recovered only with struggle or second-attempt hint.
   - 3 (Good): all required propositions covered accurately.
   - 4 (Easy): complete, crisp, and covers optional nuance too.

Return ONLY valid JSON:
{
  "status": "socratic_followup" | "completed",
  "proposition_results": [
    {"id": "p1", "status": "covered" | "partial" | "missing", "note": "brief explanation"}
  ],
  "detected_errors": ["..."],
  "feedback": "Concise pedagogical feedback acknowledging what is right and what is missing",
  "socratic_question": "Single guiding question if status == socratic_followup, else null",
  "suggested_rating": 1 | 2 | 3 | 4
}"""

    user_prompt = json.dumps(
        {
            "card_title": card["title"],
            "card_language": card["language"],
            "prompt_latex": card["prompt_latex"],
            "formal_synthesis_latex": card["formal_synthesis_latex"],
            "atomic_rubric": card["atomic_rubric"],
            "attempt_count": attempt_count,
            "confidence_level": confidence_level,
            "prior_socratic_question": prior_socratic_question,
            "student_text_or_transcript": transcript,
            "student_scratchpad_latex": scratchpad_latex,
        },
        ensure_ascii=False,
    )

    verdict = router.complete_json("socratic_evaluator", system_prompt, user_prompt)
    status = verdict.get("status", "completed")
    if attempt_count == 2:
        status = "completed"
    verdict["status"] = status

    suggested_rating = int(verdict.get("suggested_rating", 3))
    suggested_rating = max(1, min(4, suggested_rating))
    verdict["suggested_rating"] = suggested_rating
    verdict["transcript_text"] = transcript

    if status == "completed":
        hypercorrection = confidence_level == 3 and suggested_rating in (1, 2)
        verdict["hypercorrection_triggered"] = hypercorrection
        verdict["formal_synthesis_latex"] = card["formal_synthesis_latex"]
        verdict["back_svg_path"] = card.get("back_svg_path")

        current_fsrs = {
            "state_dict": card["fsrs_state_dict"],
            "reps": card.get("reps", 0),
            "lapses": card.get("lapses", 0),
        }
        new_fsrs = apply_fsrs_review(current_fsrs, suggested_rating, desired_retention=desired_retention)
        vault.update_fsrs_and_log_review(
            card_id=card["id"],
            new_fsrs=new_fsrs,
            confidence_level=confidence_level,
            rating=suggested_rating,
            attempt_count=attempt_count,
            transcript_text=transcript,
            scratchpad_latex=scratchpad_latex,
            rubric_evaluation=verdict,
            socratic_followup=prior_socratic_question,
            hypercorrection_triggered=hypercorrection,
        )
        verdict["next_due"] = new_fsrs["due"]
    else:
        verdict["hypercorrection_triggered"] = False

    return verdict
