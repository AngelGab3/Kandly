"""Tests for Phase 1 pure-algorithmic local engine in studio_worker (zero API calls)."""

from __future__ import annotations

import base64
import math
from pathlib import Path
from typing import Any

from fastapi.testclient import TestClient
from studio_worker.config import load_app_config
from studio_worker.entrypoints.api import create_app
from studio_worker.services.local_engine import (
    distill_flashcards_locally,
    hybrid_semantic_similarity,
    normalize_math_text,
    occlude_svg_labels,
    structure_notes_locally,
)


class _NoApiRouter:
    """Test router simulating 100% offline mode with zero ready LLM/embedding models."""

    def has_ready_model(self, role: str) -> bool:
        return False

    def complete_json(self, role: str, system_prompt: str, user_prompt: str) -> dict[str, Any]:
        raise AssertionError("LLM complete_json must not be called in offline mode")

    def inspect_image_json(
        self,
        role: str,
        image_path: Path,
        system_prompt: str,
        user_prompt: str,
    ) -> dict[str, Any]:
        raise AssertionError("LLM inspect_image_json must not be called in offline mode")

    def embed_texts(self, texts: list[str], role: str = "embeddings") -> list[list[float]]:
        return []

    def transcribe_audio(
        self,
        audio_path: Path,
        glossary_terms: list[str] | None = None,
    ) -> str:
        return ""


def test_normalize_math_text_and_structure_notes_locally() -> None:
    assert (
        normalize_math_text("∂ψ/∂t = α·√(x+1) + |ψ>", for_latex_block=True)
        == r"\frac{\partial \psi}{\partial t} = \alpha \cdot \sqrt{x + 1} + \ket{\psi}"
    )

    raw_notes = """
Teorema (Stokes): Si Ω es una variedad orientada, entonces el flujo del rotacional equivale a la integral de frontera.

∇ × E = -∂B/∂t

Definición: Un campo conservativo es aquel cuyo rotacional se anula en un dominio simplemente conexo.
"""
    clean_md = structure_notes_locally(
        "Cálculo Vectorial", raw_notes, language="es", mode="faithful_clean"
    )
    assert "# Cálculo Vectorial" in clean_md
    assert "> **Teorema (Stokes):**" in clean_md
    assert "> **Definición:**" in clean_md
    assert "$$\n\\nabla \\times E = -\\frac{\\partial B}{\\partial t}\n$$" in clean_md
    assert "Nota de apoyo" not in clean_md

    enriched_md = structure_notes_locally(
        "Cálculo Vectorial", raw_notes, language="es", mode="enriched_study"
    )
    assert "> **Nota de apoyo:**" in enriched_md


def test_occlude_svg_and_distill_multi_archetype_flashcards(tmp_path: Path) -> None:
    sample_svg = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 420 260">
  <line x1="60" y1="200" x2="340" y2="200" stroke="#1E1B18" stroke-width="2" />
  <text x="180" y="95" fill="#1E1B18" font-size="13">y = mx + b</text>
  <text x="260" y="185" fill="#1E1B18" font-size="13">pendiente m</text>
</svg>"""

    front_svg, back_svg, hidden = occlude_svg_labels(sample_svg, max_hidden=2)
    assert hidden == ["y = mx + b", "pendiente m"]
    assert "[1?]" in front_svg
    assert "[2?]" in front_svg
    assert "y = mx + b" not in front_svg
    assert "y = mx + b" in back_svg

    corpus = f"""
# Electrodinámica

> **Teorema (Gauss):** Si S es una superficie cerrada que encierra carga Q, entonces el flujo neto es proporcional a Q.

$$
\\nabla \\cdot E = \\frac{{\\rho}}{{\\varepsilon_0}}
$$

{sample_svg}

> **Definición:** La densidad de carga volumétrica mide la carga eléctrica por unidad de volumen.
"""

    existing = [
        {
            "notebook_id": "nb-other",
            "notebook_title": "Cálculo Vectorial",
            "title": "Teorema de Divergencia",
            "summary_latex": "Flujo neto en superficie cerrada equivale a la integral de divergencia del campo.",
        }
    ]
    res = distill_flashcards_locally(
        title="Electrodinámica",
        subject_area="physics",
        corpus=corpus,
        language="es",
        max_cards=5,
        notebook_id="nb-electro",
        existing_concepts=existing,
        output_graphics_dir=tmp_path / "gfx",
    )
    cards = res["cards"]
    assert len(cards) >= 4
    archetypes = {c["archetype"] for c in cards}
    assert {"hypothesis_breaker", "visual_prediction", "oral_synthesis", "semantic_bridge"} <= archetypes

    for card in cards:
        props = card["atomic_rubric"]["propositions"]
        assert len(props) >= 2
        assert math.isclose(sum(float(p["weight"]) for p in props), 1.0, abs_tol=0.05)
        assert card["glossary_terms"]

    assert hybrid_semantic_similarity("Teorema de Gauss flujo", "flujo de Gauss") > 0.3


def test_api_endpoints_work_100_percent_offline_without_llm(tmp_path: Path) -> None:
    cfg = load_app_config()
    cfg.paths.vault_dir = tmp_path / "vault"
    cfg.paths.vault_dir.mkdir(parents=True, exist_ok=True)
    client = TestClient(create_app(cfg=cfg, router=_NoApiRouter()))

    nb = client.post(
        "/notebooks",
        json={
            "title": "Mecánica Cuántica",
            "subject_area": "physics",
            "language": "es",
        },
    ).json()
    page_id = nb["pages"][0]["id"]

    client.post(
        f"/notebooks/{nb['id']}/ops",
        json={
            "ops": [
                {
                    "client_op_id": "op_txt_1",
                    "page_id": page_id,
                    "op_type": "upsert_object",
                    "payload": {
                        "object": {
                            "id": "obj_txt_1",
                            "page_id": page_id,
                            "object_type": "text",
                            "x": 40,
                            "y": 40,
                            "width": 400,
                            "height": 80,
                            "data": {
                                "text": "Teorema (Espectral): Si un operador es autoadjunto, entonces sus eigenvalores son reales."
                            },
                        }
                    },
                },
                {
                    "client_op_id": "op_tex_1",
                    "page_id": page_id,
                    "op_type": "upsert_object",
                    "payload": {
                        "object": {
                            "id": "obj_tex_1",
                            "page_id": page_id,
                            "object_type": "latex",
                            "x": 40,
                            "y": 140,
                            "width": 260,
                            "height": 60,
                            "data": {"latex": r"H \ket{\psi} = E \ket{\psi}"},
                        }
                    },
                },
            ]
        },
    )

    doc_resp = client.post(
        f"/notebooks/{nb['id']}/structured-doc",
        json={"language": "es", "mode": "enriched_study"},
    )
    assert doc_resp.status_code == 200
    md = doc_resp.json()["markdown"]
    assert "> **Teorema (Espectral):**" in md
    assert "> **Nota de apoyo:**" in md

    fc_resp = client.post(
        "/flashcards/generate-now",
        json={"notebook_ids": [nb["id"]], "max_cards_per_notebook": 3, "language": "es"},
    )
    assert fc_resp.status_code == 200
    assert fc_resp.json()["created_cards"] >= 2

    png_b64 = base64.b64encode(b"\x89PNG\r\n\x1a\n").decode("ascii")
    lasso_resp = client.post(
        "/lasso/distill-cards",
        json={
            "notebook_id": nb["id"],
            "page_id": page_id,
            "page_index": 0,
            "anchor_bbox": {"x": 0.1, "y": 0.2, "width": 0.4, "height": 0.2},
            "image_base64": png_b64,
            "latex_hint": r"[\hat{x}, \hat{p}] = i\hbar",
            "subject_area": "physics",
            "language": "es",
        },
    )
    assert lasso_resp.status_code == 200
    assert len(lasso_resp.json()["card_ids"]) >= 1
