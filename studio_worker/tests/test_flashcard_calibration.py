"""Tests for source-grounded, atomic, and archetype-gated flashcard calibration."""

from __future__ import annotations

from pathlib import Path
from typing import Any

import pytest
from fastapi.testclient import TestClient
from studio_worker.config import load_app_config
from studio_worker.entrypoints.api import create_app
from studio_worker.services.flashcard_calibrator import (
    build_grounded_flashcard_prompts,
    compute_content_budget,
    find_real_bridge_candidate,
    format_synthesis_with_support_note,
    sanitize_generated_cards,
    select_allowed_archetypes,
)

_PRUEBA_2_NOTE = (
    "# Repaso Algebra lineal\n\n"
    r"Una matriz orthogonal $M \in \mathbb{R}^{2\times 2}$ cumple que si "
    r"$M = [e_1 \mid e_2]$, entonces $\langle e_i, e_j \rangle = \delta_{ij}$ "
    r"y ademas $\|M\vec{v}\| = \|\vec{v}\|$"
)


class _RecordingCalibrationRouter:
    def __init__(self, cards_response: list[dict[str, Any]] | None = None) -> None:
        self.calls: list[tuple[str, str]] = []
        self.cards_response = cards_response if cards_response is not None else []

    def has_ready_model(self, role: str) -> bool:
        return role == "pedagogical_architect"

    def complete_json(self, role: str, system_prompt: str, user_prompt: str) -> dict[str, Any]:
        self.calls.append((system_prompt, user_prompt))
        return {
            "concept_title": "Matrices ortogonales",
            "summary_latex": _PRUEBA_2_NOTE,
            "cards": self.cards_response,
        }

    def inspect_image_json(
        self,
        role: str,
        image_path: Path,
        system_prompt: str,
        user_prompt: str,
    ) -> dict[str, Any]:
        return {}

    def embed_texts(self, texts: list[str], role: str = "embeddings") -> list[list[float]]:
        return []

    def transcribe_audio(
        self,
        audio_path: Path,
        glossary_terms: list[str] | None = None,
    ) -> str:
        return ""


def test_content_budget_empty_and_boilerplate_are_skipped() -> None:
    empty_cases = [
        "",
        "   \n\n",
        "---\ntitle: Prueba\n---\n\n## Página 1\n\n> [!info] Cuaderno Kandly Studio · Tamaño Carta\n> PDF vectorial: [[Prueba.pdf]]",
        "> **Nota:** Se detectaron 12 trazos manuscritos en 1 página(s).",
        "Cuaderno: Borrador (mathematics).",
    ]
    for sample in empty_cases:
        budget = compute_content_budget(sample, requested_max=6)
        assert budget.is_empty_source is True
        assert budget.effective_max_cards == 0


def test_content_budget_prueba_2_gates_archetypes_and_caps_count() -> None:
    budget = compute_content_budget(_PRUEBA_2_NOTE, requested_max=5)
    assert budget.is_empty_source is False
    assert budget.effective_max_cards == 2
    assert budget.has_visual is False
    assert budget.has_conditional is True
    assert select_allowed_archetypes(
        has_visual=budget.has_visual,
        has_conditional=budget.has_conditional,
        bridge_candidate=None,
    ) == ["oral_synthesis", "hypothesis_breaker"]


def test_content_budget_allows_visual_prediction_only_with_diagram() -> None:
    svg_note = (
        "# Campo Vectorial\n\n"
        '<svg viewBox="0 0 100 100"><text x="10" y="20">E</text></svg>'
    )
    budget = compute_content_budget(svg_note, requested_max=4)
    assert budget.is_empty_source is False
    assert budget.has_visual is True
    assert "visual_prediction" in select_allowed_archetypes(
        has_visual=budget.has_visual,
        has_conditional=budget.has_conditional,
        bridge_candidate=None,
    )


def test_format_synthesis_with_support_note_strips_bold_and_prefixes() -> None:
    out_es = format_synthesis_with_support_note(
        r"$\langle e_i, e_j \rangle = \delta_{ij}$.",
        "> **Nota de apoyo:** Significa que las columnas son unitarias y perpendiculares.",
        "es",
    )
    assert "**" not in out_es
    assert out_es.endswith(
        "\n\nNota de apoyo: Significa que las columnas son unitarias y perpendiculares."
    )

    out_en = format_synthesis_with_support_note(
        r"$\|M\vec{v}\| = \|\vec{v}\|$.",
        "Support note: Lengths are preserved.",
        "en",
    )
    assert "**" not in out_en
    assert out_en.endswith("\n\nSupport note: Lengths are preserved.")


def test_sanitize_generated_cards_clamps_archetypes_normalizes_and_deduplicates() -> None:
    raw = [
        {
            "title": "Puente inventado",
            "archetype": "semantic_bridge",
            "prompt_latex": r"¿Qué cumple $\langle e_i, e_j \rangle$?",
            "formal_synthesis_latex": r"Cumple $\langle e_i, e_j \rangle = \delta_{ij}$.",
            "support_note": "**Intuición:** Son columnas ortonormales.",
            "atomic_rubric": {
                "propositions": [
                    {"id": "p1", "statement": "Menciona delta de Kronecker.", "required": False, "weight": 2},
                    {"id": "p2", "statement": "Identifica columnas e_i, e_j.", "required": False, "weight": 2},
                    {"id": "p3", "statement": "Extra 3.", "required": False, "weight": 1},
                    {"id": "p4", "statement": "Should be truncated.", "required": True, "weight": 5},
                ],
                "common_misconception": "Confundir índices.",
            },
        },
        {
            "title": "Puente inventado",
            "archetype": "visual_prediction",
            "prompt_latex": "Duplicada exacta por título.",
            "formal_synthesis_latex": "Duplicada.",
            "atomic_rubric": {"propositions": []},
        },
        {
            "title": "Preservación de norma",
            "archetype": "visual_prediction",
            "prompt_latex": r"¿Qué igualdad cumple $\|M\vec{v}\|$?",
            "formal_synthesis_latex": r"$\|M\vec{v}\| = \|\vec{v}\|$.",
            "atomic_rubric": {
                "propositions": [
                    {"id": "p1", "statement": "Escribe ||Mv|| = ||v||.", "required": True, "weight": 1.0}
                ]
            },
        },
        {
            "title": "Tercera tarjeta que excede el cupo",
            "archetype": "oral_synthesis",
            "prompt_latex": "¿Algo más?",
            "formal_synthesis_latex": "Excede el límite.",
            "atomic_rubric": {"propositions": []},
        },
    ]

    accepted, skipped_dups = sanitize_generated_cards(
        raw,
        allowed_archetypes=["oral_synthesis", "hypothesis_breaker"],
        max_cards=2,
        language="es",
    )
    assert len(accepted) == 2
    assert skipped_dups == 1
    assert accepted[0]["archetype"] == "oral_synthesis"
    assert accepted[0]["bridge_concept_id"] is None
    assert "Nota de apoyo: Intuición: Son columnas ortonormales." in accepted[0]["formal_synthesis_latex"]
    assert "**" not in accepted[0]["formal_synthesis_latex"]

    props = accepted[0]["atomic_rubric"]["propositions"]
    assert len(props) == 3
    assert any(p["required"] for p in props)
    assert sum(p["weight"] for p in props) == pytest.approx(1.0, abs=0.02)

    assert accepted[1]["archetype"] == "oral_synthesis"


def test_find_real_bridge_candidate_and_prompt_omits_disallowed_archetypes() -> None:
    anchor = (
        "# Álgebra Lineal\n\n"
        "Una matriz ortogonal preserva el producto interior y la norma euclidiana del vector."
    )
    concepts = [
        {
            "id": "c-same",
            "notebook_id": "nb-1",
            "notebook_title": "Prueba 2",
            "title": "Matriz ortogonal",
            "summary_latex": anchor,
        },
        {
            "id": "c-other",
            "notebook_id": "nb-2",
            "notebook_title": "Mecánica Cuántica",
            "title": "Operador unitario y norma",
            "summary_latex": "Una matriz unitaria en el espacio complejo preserva el producto interior y la norma del vector.",
        },
    ]
    bridge = find_real_bridge_candidate(anchor, "nb-1", concepts)
    assert bridge is not None
    assert bridge["id"] == "c-other"

    sys_no_bridge, user_no_bridge = build_grounded_flashcard_prompts(
        subject_area="mathematics",
        notebook_title="Prueba 2",
        corpus=_PRUEBA_2_NOTE,
        language="es",
        max_cards=2,
        allowed_archetypes=["oral_synthesis", "hypothesis_breaker"],
        bridge_candidate=None,
    )
    assert "semantic_bridge" not in sys_no_bridge
    assert "visual_prediction" not in sys_no_bridge
    assert "BRIDGE CONCEPT" not in user_no_bridge
    assert "support_note" in sys_no_bridge


def test_generate_flashcards_now_skips_empty_dedups_and_respects_page_id(tmp_path: Path) -> None:
    cfg = load_app_config()
    cfg.paths.vault_dir = tmp_path / "vault"
    cfg.paths.vault_dir.mkdir(parents=True, exist_ok=True)
    router = _RecordingCalibrationRouter(
        cards_response=[
            {
                "title": "Columnas ortonormales de M",
                "archetype": "semantic_bridge",
                "prompt_latex": r"Según la nota, ¿qué cumple $\langle e_i, e_j \rangle$?",
                "formal_synthesis_latex": r"Cumple $\langle e_i, e_j \rangle = \delta_{ij}$.",
                "support_note": "Resume ortogonalidad y norma 1.",
                "glossary_terms": ["delta de Kronecker"],
                "atomic_rubric": {
                    "propositions": [
                        {"id": "p1", "statement": r"Indica $\langle e_i, e_j \rangle = \delta_{ij}$.", "required": True, "weight": 1.0}
                    ],
                    "common_misconception": "Omitir i=j vs i≠j.",
                },
            }
        ]
    )
    client = TestClient(create_app(cfg=cfg, router=router))

    # 1. Empty notebook -> 0 cards, LLM NOT called
    empty_nb = client.post(
        "/notebooks",
        json={"title": "Vacía", "subject_area": "mathematics", "language": "es"},
    ).json()
    empty_resp = client.post(
        "/flashcards/generate-now",
        json={"notebook_ids": [empty_nb["id"]], "max_cards_per_notebook": 5, "language": "es"},
    )
    assert empty_resp.status_code == 200
    assert empty_resp.json()["created_cards"] == 0
    assert empty_resp.json()["processed_notebooks"] == 0
    assert len(router.calls) == 0

    # 2. Multi-page notebook: content on page 1 only
    nb = client.post(
        "/notebooks",
        json={
            "title": "Prueba 2",
            "subject_area": "mathematics",
            "language": "es",
            "initial_pages": 2,
        },
    ).json()
    p0_id = nb["pages"][0]["id"]
    p1_id = nb["pages"][1]["id"]
    client.post(
        f"/notebooks/{nb['id']}/ops",
        json={
            "ops": [
                {
                    "client_op_id": "op_ocr_p1",
                    "page_id": p1_id,
                    "op_type": "page_meta",
                    "payload": {"ocr_markdown": _PRUEBA_2_NOTE},
                }
            ]
        },
    )

    # Targeting empty page 0 -> 0 cards
    p0_resp = client.post(
        "/flashcards/generate-now",
        json={"notebook_ids": [nb["id"]], "page_id": p0_id, "language": "es"},
    )
    assert p0_resp.status_code == 200
    assert p0_resp.json()["created_cards"] == 0

    # Targeting page 1 -> 1 card, disallowed semantic_bridge clamped to oral_synthesis
    p1_resp = client.post(
        "/flashcards/generate-now",
        json={"notebook_ids": [nb["id"]], "page_id": p1_id, "language": "es"},
    )
    assert p1_resp.status_code == 200
    assert p1_resp.json()["created_cards"] == 1
    assert len(router.calls) == 1
    assert "Maximum allowed cards: 2" in router.calls[0][1]

    all_cards = client.get("/cards").json()["cards"]
    assert len(all_cards) == 1
    card = all_cards[0]
    assert card["archetype"] == "oral_synthesis"
    assert card["bridge_concept_id"] is None
    assert "Nota de apoyo: Resume ortogonalidad y norma 1." in card["formal_synthesis_latex"]

    # Second run on same page deduplicates existing card -> 0 new cards
    dup_resp = client.post(
        "/flashcards/generate-now",
        json={"notebook_ids": [nb["id"]], "page_id": p1_id, "language": "es"},
    )
    assert dup_resp.status_code == 200
    assert dup_resp.json()["created_cards"] == 0
    assert "Columnas ortonormales de M" in router.calls[1][1]
