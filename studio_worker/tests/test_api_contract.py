"""FastAPI HTTP contract tests using TestClient against isolated temporary vault."""

from __future__ import annotations

from datetime import UTC, datetime, timedelta
from pathlib import Path
from typing import Any

from fastapi.testclient import TestClient
from studio_worker.adapters.vault_sqlite import VaultRepository
from studio_worker.config import (
    AppConfig,
    NotificationsConfig,
    PathsConfig,
    SourcesConfig,
    StudyConfig,
)
from studio_worker.domain.fsrs import create_initial_fsrs_state
from studio_worker.entrypoints.api import create_app


class _StubApiRouter:
    def has_ready_model(self, role: str) -> bool:
        return False

    def complete_json(self, role: str, system_prompt: str, user_prompt: str) -> dict[str, Any]:
        return {
            "status": "completed",
            "proposition_results": [{"id": "p1", "status": "covered", "note": "Clear"}],
            "detected_errors": [],
            "feedback": "Well done.",
            "socratic_question": None,
            "suggested_rating": 3,
        }

    def inspect_image_json(
        self, role: str, image_path: Path, system_prompt: str, user_prompt: str
    ) -> dict[str, Any]:
        return {"latex": r"\ket{\psi}", "confidence": 0.96}

    def transcribe_audio(self, audio_path: Path, glossary_terms: list[str] | None = None) -> str:
        return ""

    def embed_texts(self, texts: list[str], role: str = "embeddings") -> list[list[float]]:
        return []


def _setup_api(tmp_path: Path) -> tuple[TestClient, str, str]:
    vault_dir = tmp_path / "vault"
    cfg = AppConfig(
        repo_root=tmp_path,
        sources=SourcesConfig(collanote_dir=tmp_path / "cnote", inbox_pdfs_dir=tmp_path / "pdf"),
        study=StudyConfig(max_new_cards_per_day=10, interleaving_ratio=0.25, target_retention=0.90),
        paths=PathsConfig(vault_dir=vault_dir, core_styles_dir=tmp_path / "styles", state_db=vault_dir / ".state.sqlite"),
        notifications=NotificationsConfig(),
    )
    vault = VaultRepository(vault_dir)
    nb_id = vault.upsert_notebook("pdf_inbox", "/tmp/geom.pdf", "Symplectic Geometry", "mathematics", "en")
    c_id = vault.insert_concept(nb_id, None, "Symplectic Form", "mathematics", "en", "$\\omega$", 0.9, [1.0, 0.0])

    due_card_id = "11111111-1111-4111-8111-111111111111"
    future_card_id = "22222222-2222-4222-8222-222222222222"

    due_fsrs = create_initial_fsrs_state(now=datetime.now(UTC) - timedelta(hours=1))
    future_fsrs = create_initial_fsrs_state(now=datetime.now(UTC) + timedelta(days=5))

    base_card = {
        "concept_id": c_id,
        "archetype": "oral_synthesis",
        "language": "en",
        "title": "Closed Non-Degenerate 2-Form",
        "prompt_latex": "Define a symplectic manifold.",
        "formal_synthesis_latex": "$(M, \\omega)$ with $d\\omega = 0$.",
        "atomic_rubric": {"propositions": [{"id": "p1", "statement": "Closed & nondegenerate", "required": True, "weight": 1.0}]},
        "glossary_terms": ["symplectic"],
        "status": "active",
        "scheduled_release_date": "2026-12-12",
    }
    vault.insert_card({"id": due_card_id, **base_card}, due_fsrs)
    vault.insert_card({"id": future_card_id, **base_card, "title": "Future Card"}, future_fsrs)
    vault.close()

    client = TestClient(create_app(cfg=cfg, router=_StubApiRouter()))
    return client, due_card_id, future_card_id


def test_api_health_due_vs_catalog_and_evaluation(tmp_path: Path) -> None:
    client, due_id, future_id = _setup_api(tmp_path)

    r_health = client.get("/health")
    assert r_health.status_code == 200
    assert r_health.json()["cards_count"] == 2
    assert r_health.json()["due_count"] == 1

    r_due = client.get("/cards/due")
    assert r_due.status_code == 200
    assert [c["id"] for c in r_due.json()["cards"]] == [due_id]

    r_all = client.get("/cards")
    assert r_all.status_code == 200
    assert {c["id"] for c in r_all.json()["cards"]} == {due_id, future_id}

    r_home = client.get("/metrics/home")
    assert r_home.status_code == 200
    assert r_home.json()["due_count"] == 1
    assert r_home.json()["active_total"] == 2

    # Graphic traversal protection
    r_trav = client.get("/graphics/../../etc/passwd")
    assert r_trav.status_code in (403, 404)

    # Evaluate then override (single FSRS advance)
    r_eval = client.post(
        "/functions/v1/evaluate-answer",
        json={"card_id": due_id, "confidence_level": 2, "student_text": "Closed and nondegenerate"},
    )
    assert r_eval.status_code == 200
    assert r_eval.json()["reps"] == 1

    r_override = client.post(f"/cards/{due_id}/override-rating", json={"rating": 4})
    assert r_override.status_code == 200
    assert r_override.json()["reps"] == 1
    assert r_override.json()["rating"] == 4
