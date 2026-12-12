"""Tests for Socratic evaluator, hypercorrection triggers, and single-advance rating override."""

from __future__ import annotations

from pathlib import Path
from typing import Any

from studio_worker.adapters.vault_sqlite import VaultRepository
from studio_worker.domain.fsrs import create_initial_fsrs_state
from studio_worker.services.evaluator import evaluate_answer, override_card_rating


class _FakeEvalLlm:
    def __init__(self, suggested_rating: int = 2) -> None:
        self.suggested_rating = suggested_rating
        self.calls = 0

    def has_ready_model(self, role: str) -> bool:
        return False

    def complete_json(self, role: str, system_prompt: str, user_prompt: str) -> dict[str, Any]:
        self.calls += 1
        return {
            "status": "completed",
            "proposition_results": [
                {"id": "p1", "status": "partial", "note": "Missed condition"},
            ],
            "detected_errors": ["Confused pure vector with density operator"],
            "feedback": "Review purity trace condition.",
            "socratic_question": None,
            "suggested_rating": self.suggested_rating,
        }

    def inspect_image_json(
        self, role: str, image_path: Path, system_prompt: str, user_prompt: str
    ) -> dict[str, Any]:
        return {}

    def transcribe_audio(self, audio_path: Path, glossary_terms: list[str] | None = None) -> str:
        return ""

    def embed_texts(self, texts: list[str], role: str = "embeddings") -> list[list[float]]:
        return []


def _seed_card(vault: VaultRepository) -> str:
    nb_id = vault.upsert_notebook("pdf_inbox", "/tmp/sample.pdf", "Quantum", "physics", "en")
    c_id = vault.insert_concept(
        notebook_id=nb_id,
        page_id=None,
        title="Density Matrix Purity",
        subject_area="physics",
        language="en",
        summary_latex="$\\operatorname{Tr}(\\rho^2) = 1$",
        importance_score=0.9,
        embedding=[1.0, 0.0],
    )
    return vault.insert_card(
        {
            "id": "card-eval-001",
            "concept_id": c_id,
            "archetype": "hypothesis_breaker",
            "language": "en",
            "title": "Density Matrix Purity",
            "prompt_latex": "State the purity criterion.",
            "formal_synthesis_latex": "$\\operatorname{Tr}(\\rho^2) \\le 1$.",
            "atomic_rubric": {
                "propositions": [{"id": "p1", "statement": "Purity condition", "required": True, "weight": 1.0}],
                "common_misconception": "Pure state vector is always enough",
            },
            "glossary_terms": ["density matrix"],
            "status": "active",
            "scheduled_release_date": "2026-12-12",
        },
        create_initial_fsrs_state(),
    )


def test_evaluate_then_override_rating_advances_fsrs_only_once(tmp_path: Path) -> None:
    vault = VaultRepository(tmp_path / "vault")
    try:
        card_id = _seed_card(vault)
        card = vault.get_card_by_prefix(card_id)
        assert card is not None

        llm = _FakeEvalLlm(suggested_rating=2)
        eval_res = evaluate_answer(
            card=card,
            confidence_level=3,
            attempt_count=1,
            router=llm,
            vault=vault,
            student_text="Every state is a ket vector.",
        )
        assert eval_res["suggested_rating"] == 2
        assert eval_res["hypercorrection_triggered"] is True
        assert eval_res["reps"] == 1

        # Override from Hard (2) to Easy (4): must recompute from pre_review_fsrs_json (reps MUST stay 1!)
        override_res = override_card_rating(
            vault=vault,
            card_prefix=card_id,
            rating=4,
            review_log_id=str(eval_res["review_log_id"]),
        )
        assert override_res["rating"] == 4
        assert override_res["reps"] == 1
        assert override_res["hypercorrection_triggered"] is False

        latest_card = vault.get_card_by_prefix(card_id)
        assert latest_card is not None
        assert int(latest_card["reps"]) == 1
        latest_log = vault.get_latest_review_log(card_id)
        assert latest_log is not None
        assert int(latest_log["rating"]) == 4
        assert int(latest_log["hypercorrection_triggered"]) == 0
        # Override never invokes the LLM
        assert llm.calls == 1
    finally:
        vault.close()
