"""Comprehensive tests for Kandly Studio v2 backend endpoints, folders, batch delete,
structured editorial document generation, on-demand flashcards, and 6 editorial themes."""

from __future__ import annotations

from pathlib import Path
from typing import Any

import pytest
from core_styles.lab_style import THEME_PALETTES, apply_course_style
from fastapi.testclient import TestClient
from studio_worker.adapters.graphic_compiler import tikz_theme_preamble
from studio_worker.config import load_app_config
from studio_worker.entrypoints.api import create_app


class _StubV2Router:
    def has_ready_model(self, role: str) -> bool:
        return True

    def complete_json(self, role: str, system_prompt: str, user_prompt: str) -> dict[str, Any]:
        if "structured" in system_prompt.lower() or "typesetter" in system_prompt.lower():
            return {
                "markdown": (
                    "# Análisis Matemático II\n\n"
                    "> **Teorema (Stokes):** $\\int_{\\partial \\Omega} \\omega = \\int_\\Omega d\\omega$.\n"
                )
            }
        return {
            "concept_title": "Teorema de Stokes",
            "summary_latex": r"\int_{\partial \Omega} \omega = \int_\Omega d\omega",
            "cards": [
                {
                    "title": "Condiciones del Teorema de Stokes",
                    "archetype": "hypothesis_breaker",
                    "prompt_latex": r"¿Qué hipótesis de orientación requiere $\int_{\partial \Omega}\omega = \int_\Omega d\omega$?",
                    "formal_synthesis_latex": r"$\Omega$ variedad orientada con frontera suave y orientación inducida.",
                    "glossary_terms": ["Stokes", "forma diferencial"],
                    "atomic_rubric": {
                        "propositions": [
                            {
                                "id": "p1",
                                "statement": "Orientación inducida en la frontera.",
                                "required": True,
                                "weight": 1.0,
                            }
                        ],
                        "common_misconception": "Olvidar compacidad del soporte.",
                    },
                }
            ],
        }

    def inspect_image_json(
        self,
        role: str,
        image_path: Path,
        system_prompt: str,
        user_prompt: str,
    ) -> dict[str, Any]:
        return {"markdown": "# Página OCR\n\n$$\\nabla \\cdot E = \\rho / \\varepsilon_0$$"}

    def embed_texts(self, texts: list[str], role: str = "embeddings") -> list[list[float]]:
        return [[0.1, 0.2, 0.3] for _ in texts]

    def transcribe_audio(
        self,
        audio_path: Path,
        glossary_terms: list[str] | None = None,
    ) -> str:
        return ""


def _make_client(tmp_path: Path) -> TestClient:
    cfg = load_app_config()
    cfg.paths.vault_dir = tmp_path / "vault"
    cfg.paths.vault_dir.mkdir(parents=True, exist_ok=True)
    app = create_app(cfg=cfg, router=_StubV2Router())
    return TestClient(app)


def test_folders_crud_and_flashcard_inclusion_filter(tmp_path: Path) -> None:
    client = _make_client(tmp_path)

    # Create 2 folders: one included in flashcards, one excluded
    f_inc = client.post(
        "/folders",
        json={
            "name": "Análisis Matemático II",
            "subject_area": "mathematics",
            "cover_color": "#2563EB",
            "include_in_flashcards": True,
        },
    )
    assert f_inc.status_code == 200
    f_inc_id = f_inc.json()["id"]

    f_exc = client.post(
        "/folders",
        json={
            "name": "Borradores",
            "subject_area": "interdisciplinary",
            "cover_color": "#64748B",
            "include_in_flashcards": False,
        },
    )
    assert f_exc.status_code == 200
    f_exc_id = f_exc.json()["id"]

    # Create one notebook inside each folder
    nb1 = client.post(
        "/notebooks",
        json={
            "title": "Formas Diferenciales",
            "subject_area": "mathematics",
            "folder_id": f_inc_id,
            "folder_name": "Análisis Matemático II",
            "cover_style": "editorial",
        },
    ).json()
    nb2 = client.post(
        "/notebooks",
        json={
            "title": "Notas rápidas sueltas",
            "subject_area": "interdisciplinary",
            "folder_id": f_exc_id,
            "folder_name": "Borradores",
        },
    ).json()

    # Rename folder -> propagates to linked notebook folder_name
    renamed = client.patch(f"/folders/{f_inc_id}", json={"name": "Análisis II · Honores"})
    assert renamed.status_code == 200
    assert renamed.json()["notebook_count"] == 1
    nb1_fresh = client.get(f"/notebooks/{nb1['id']}").json()
    assert nb1_fresh["folder_name"] == "Análisis II · Honores"

    # Populate nb1 with real study content so density gating allows card generation
    patch_nb1 = client.patch(
        f"/notebooks/{nb1['id']}",
        json={
            "structured_doc_markdown": (
                "# Formas Diferenciales\n\n"
                "> **Teorema (Stokes):** Si $\\Omega$ es una variedad orientada con frontera suave, "
                "entonces $\\int_{\\partial \\Omega} \\omega = \\int_\\Omega d\\omega$."
            )
        },
    )
    assert patch_nb1.status_code == 200

    # Generate flashcards now with no explicit filter -> ONLY processes the included folder!
    gen = client.post("/flashcards/generate-now", json={})
    assert gen.status_code == 200
    gen_data = gen.json()
    assert gen_data["processed_notebooks"] == 1
    assert gen_data["created_cards"] == 1
    card_ids = gen_data["card_ids"]

    # Batch-delete generated flashcards
    del_cards = client.post("/cards/batch-delete", json={"ids": card_ids})
    assert del_cards.status_code == 200
    assert del_cards.json()["deleted_count"] == 1

    # Batch-delete notebooks (creates Git Time Machine safety snapshot)
    del_nbs = client.post("/notebooks/batch-delete", json={"ids": [nb1["id"], nb2["id"]]})
    assert del_nbs.status_code == 200
    assert del_nbs.json()["deleted_count"] == 2
    assert del_nbs.json()["backup_commit"] is not None

    # Delete folder cleanly
    del_f = client.delete(f"/folders/{f_exc_id}")
    assert del_f.status_code == 200
    assert len(client.get("/folders").json()["folders"]) == 1


def test_structured_editorial_document_generation_and_persistence(tmp_path: Path) -> None:
    client = _make_client(tmp_path)
    nb = client.post(
        "/notebooks",
        json={
            "title": "Geometría Diferencial",
            "subject_area": "mathematics",
            "language": "es",
        },
    ).json()
    page_id = nb["pages"][0]["id"]

    # Add a LaTeX object to the page first
    client.post(
        f"/notebooks/{nb['id']}/ops",
        json={
            "ops": [
                {
                    "client_op_id": "op_tex_1",
                    "page_id": page_id,
                    "op_type": "upsert_object",
                    "payload": {
                        "object": {
                            "id": "obj_tex_1",
                            "page_id": page_id,
                            "object_type": "latex",
                            "x": 50,
                            "y": 50,
                            "width": 200,
                            "height": 60,
                            "data": {"latex": r"\int_{\partial\Omega} \omega = \int_\Omega d\omega"},
                        }
                    },
                }
            ]
        },
    )

    resp = client.post(
        f"/notebooks/{nb['id']}/structured-doc",
        json={"language": "es", "theme_mode": "study_blue"},
    )
    assert resp.status_code == 200
    data = resp.json()
    assert data["ok"] is True
    assert "Teorema" in data["markdown"]
    assert "\\documentclass" in data["latex_document"]

    # Persisted on notebook document
    reloaded = client.get(f"/notebooks/{nb['id']}").json()
    assert "Teorema" in reloaded["structured_doc_markdown"]


def test_all_six_editorial_graphics_themes(monkeypatch: pytest.MonkeyPatch) -> None:
    import matplotlib as mpl

    expected = {"paper", "ink", "study_blue", "nordic_night", "sage_forest", "academic_sepia"}
    assert set(THEME_PALETTES.keys()) == expected
    for theme_name in expected:
        apply_course_style(theme=theme_name)
        assert mpl.rcParams["figure.facecolor"] == THEME_PALETTES[theme_name]["bg"]
        preamble = tikz_theme_preamble(theme_name)
        if theme_name == "paper":
            assert preamble == ""
        else:
            assert preamble.startswith(r"\kandlysettheme")

    # Verify apply_course_style() with default theme reads KANDLY_GRAPHIC_THEME from environment
    monkeypatch.setenv("KANDLY_GRAPHIC_THEME", "nordic_night")
    apply_course_style()
    assert mpl.rcParams["figure.facecolor"] == THEME_PALETTES["nordic_night"]["bg"]
    assert mpl.rcParams["text.color"] == THEME_PALETTES["nordic_night"]["fg"]

    # Verify study_graphics.sty defines dark butterbg/lavenderbg for nordic_night
    sty_text = (Path(__file__).resolve().parents[2] / "core_styles" / "study_graphics.sty").read_text(
        encoding="utf-8"
    )
    nordic_block = sty_text.split(r"\kandlysetthemenordicnight")[1].split(r"\newcommand")[0]
    assert "butterbg" in nordic_block
    assert "lavenderbg" in nordic_block


def test_custom_and_empty_subject_area_and_night_themes(tmp_path: Path) -> None:
    client = _make_client(tmp_path)

    # Empty subject_area (untagged notebook created on iPad) must NOT return 422
    nb_empty = client.post(
        "/notebooks",
        json={
            "title": "Apuntes sin etiqueta",
            "subject_area": "",
            "cover_style": "minimal",
        },
    )
    assert nb_empty.status_code == 200
    nb_empty_id = nb_empty.json()["id"]

    # Custom user tag subject_area must NOT return 422
    nb_custom = client.post(
        "/notebooks",
        json={
            "title": "Biología Celular",
            "subject_area": "Biología",
            "cover_style": "classic",
        },
    )
    assert nb_custom.status_code == 200
    nb_custom_id = nb_custom.json()["id"]

    # Desktop widget summary must list both notebooks
    summary = client.get("/api/desktop/summary?recent_limit=4")
    assert summary.status_code == 200
    titles = {nb["title"] for nb in summary.json()["recent_notebooks"]}
    assert {"Apuntes sin etiqueta", "Biología Celular"} <= titles

    # structured-doc must accept sage_night and sepia_night themes without 422
    for theme in ("sage_night", "sepia_night"):
        r = client.post(
            f"/notebooks/{nb_empty_id}/structured-doc",
            json={"language": "es", "theme_mode": theme},
        )
        assert r.status_code == 200, f"failed for theme={theme}: {r.text}"

    # custom-tagged folder also accepted
    folder = client.post(
        "/folders",
        json={"name": "Medicina", "subject_area": "Biología"},
    )
    assert folder.status_code == 200

    # custom-tagged notebook update also accepted
    patch = client.patch(
        f"/notebooks/{nb_custom_id}",
        json={"subject_area": "Anatomía"},
    )
    assert patch.status_code == 200
