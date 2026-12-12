"""Tests for 6-stage resumable synthesis pipeline, LaTeX repairs, and PDF pixel+text hashing."""

from __future__ import annotations

import zipfile
from pathlib import Path
from typing import Any

import pymupdf as fitz
from studio_worker.adapters.collanote_reader import compute_pdf_page_hash
from studio_worker.adapters.state_store import StateStore
from studio_worker.adapters.vault_sqlite import VaultRepository
from studio_worker.config import (
    AppConfig,
    NotificationsConfig,
    PathsConfig,
    SourcesConfig,
    StudyConfig,
)
from studio_worker.services.pipeline import (
    extract_tikzpicture_only,
    process_notebook,
    repair_latex_control_chars,
    stage_audit,
    stage_distill,
    stage_extract,
    stage_graphic,
    stage_persist_card,
    stage_rubric,
)


class _FakePipelineLlm:
    def __init__(self, fail_on_rubric_call: int | None = None) -> None:
        self.extract_calls = 0
        self.rubric_calls = 0
        self.fail_on_rubric_call = fail_on_rubric_call

    def has_ready_model(self, role: str) -> bool:
        return False

    def inspect_image_json(
        self, role: str, image_path: Path, system_prompt: str, user_prompt: str
    ) -> dict[str, Any]:
        self.extract_calls += 1
        return {
            "language": "en",
            "subject_area": "physics",
            "clean_markdown_latex": "# Density Operators\nPure vs mixed states.",
            "concepts": [
                {
                    "title": "Von Neumann Entropy",
                    "summary_latex": "$S(\\rho) = -\\operatorname{Tr}(\\rho \\log \\rho)$",
                    "importance_score": 0.92,
                    "glossary_terms": ["density matrix", "entropy"],
                    "recommended_archetype": "oral_synthesis",
                    "graphic_plan": {"engine": "none", "visual_goal": ""},
                },
                {
                    "title": "Spectral Decomposition of Hermitian Operators",
                    "summary_latex": "$A = \\sum_i \\lambda_i P_i$",
                    "importance_score": 0.85,
                    "glossary_terms": ["spectral theorem", "projector"],
                    "recommended_archetype": "hypothesis_breaker",
                    "graphic_plan": {"engine": "none", "visual_goal": ""},
                },
            ],
        }

    def embed_texts(self, texts: list[str], role: str = "embeddings") -> list[list[float]]:
        vecs: list[list[float]] = []
        for idx, _ in enumerate(texts):
            v = [0.0] * 8
            v[idx % 8] = 1.0
            vecs.append(v)
        return vecs

    def complete_json(self, role: str, system_prompt: str, user_prompt: str) -> dict[str, Any]:
        self.rubric_calls += 1
        if self.fail_on_rubric_call is not None and self.rubric_calls == self.fail_on_rubric_call:
            raise RuntimeError("Simulated mid-pipeline crash on card 2")
        return {
            "title": "Disciplinary Concept Title",
            "prompt_latex": "State the invariant and boundary conditions.",
            "formal_synthesis_latex": "Formal synthesis explanation.",
            "atomic_rubric": {
                "propositions": [
                    {"id": "p1", "statement": "States core invariant", "required": True, "weight": 0.6},
                    {"id": "p2", "statement": "Explains boundary case", "required": True, "weight": 0.4},
                ],
                "common_misconception": "Ignoring positivity",
            },
            "glossary_terms": ["density matrix"],
            "front_graphic_code": "",
            "back_graphic_code": "",
        }

    def transcribe_audio(self, audio_path: Path, glossary_terms: list[str] | None = None) -> str:
        return ""


def _make_test_cfg(tmp_path: Path) -> AppConfig:
    inbox = tmp_path / "inbox"
    inbox.mkdir(parents=True, exist_ok=True)
    return AppConfig(
        repo_root=tmp_path,
        sources=SourcesConfig(collanote_dir=tmp_path / "cnote", inbox_pdfs_dir=inbox),
        study=StudyConfig(max_new_cards_per_day=10, interleaving_ratio=0.25, target_retention=0.90),
        paths=PathsConfig(
            vault_dir=tmp_path / "vault",
            core_styles_dir=Path("/Users/vero/Documents/My_notes/core_styles"),
            state_db=tmp_path / "vault" / ".studio_state.sqlite",
        ),
        notifications=NotificationsConfig(),
    )


def _write_pdf(pdf_path: Path, draw_circle: bool) -> None:
    doc = fitz.open()
    page = doc.new_page(width=200, height=200)
    if draw_circle:
        page.draw_circle((100, 100), 40, color=(0.9, 0.3, 0.0), width=3)
    else:
        page.draw_rect(fitz.Rect(40, 40, 160, 160), color=(0.1, 0.2, 0.4), width=3)
    doc.save(str(pdf_path))
    doc.close()


def test_pdf_page_hash_distinguishes_textless_graphical_pages(tmp_path: Path) -> None:
    p1 = tmp_path / "circle.pdf"
    p2 = tmp_path / "rect.pdf"
    _write_pdf(p1, draw_circle=True)
    _write_pdf(p2, draw_circle=False)

    with fitz.open(p1) as d1, fitz.open(p2) as d2:
        h1 = compute_pdf_page_hash(d1[0])
        h2 = compute_pdf_page_hash(d2[0])
    assert h1 != h2


def test_repair_latex_control_chars_fixes_common_sequences() -> None:
    broken = "\x08egin{tikzpicture} \\node{\theta + \tau \times \to \nabla \beta \rho}; \\end{tikzpicture}"
    repaired = repair_latex_control_chars(broken)
    assert "\\begin{tikzpicture}" in repaired
    assert "\\theta" in repaired
    assert "\\tau" in repaired
    assert "\\times" in repaired
    assert "\\to" in repaired
    assert "\\nabla" in repaired
    assert "\\beta" in repaired
    assert "\\rho" in repaired
    assert extract_tikzpicture_only(f"```latex\n{broken}\n```").startswith("\\begin{tikzpicture}")


def test_pipeline_resumes_from_checkpoint_without_duplicates(tmp_path: Path) -> None:
    cfg = _make_test_cfg(tmp_path)
    pdf_path = cfg.sources.inbox_pdfs_dir / "quantum_notes.pdf"
    _write_pdf(pdf_path, draw_circle=True)

    vault = VaultRepository(cfg.paths.vault_dir)
    state_db = StateStore(cfg.paths.state_db)
    try:
        crashing_llm = _FakePipelineLlm(fail_on_rubric_call=2)
        try:
            process_notebook("quantum_notes", cfg, crashing_llm, vault, state_db)
            raise AssertionError("Expected simulated crash on card 2")
        except RuntimeError as exc:
            assert "Simulated mid-pipeline crash" in str(exc)

        # Card 1 persisted; page still not marked processed, checkpoint holds concepts + completed card 1
        assert len(vault.list_cards()) == 1
        assert crashing_llm.extract_calls == 1

        # Resume with healthy LLM: must NOT re-extract or duplicate concepts or card 1
        healthy_llm = _FakePipelineLlm(fail_on_rubric_call=None)
        summary = process_notebook("quantum_notes", cfg, healthy_llm, vault, state_db)
        assert healthy_llm.extract_calls == 0
        assert healthy_llm.rubric_calls == 1
        assert summary.cards_created == 1
        assert len(vault.list_cards()) == 2
        assert state_db.has_page_changed(str(pdf_path), "pdf_page_0", compute_pdf_page_hash(fitz.open(pdf_path)[0])) is False
    finally:
        vault.close()
        state_db.close()


def test_explicit_six_pipeline_stages_standalone(tmp_path: Path) -> None:
    cfg = _make_test_cfg(tmp_path)
    pdf_path = cfg.sources.inbox_pdfs_dir / "stage_test.pdf"
    _write_pdf(pdf_path, draw_circle=True)
    png_path = tmp_path / "preview.png"
    with fitz.open(pdf_path) as doc:
        doc[0].get_pixmap(dpi=100).save(str(png_path))

    vault = VaultRepository(cfg.paths.vault_dir)
    llm = _FakePipelineLlm()
    try:
        extracted = stage_extract(png_path, "StageTest", llm)
        _, distilled, c_ext, _ = stage_distill(
            extracted=extracted,
            source_path=str(pdf_path),
            page_index=0,
            page_key="pdf_page_0",
            page_hash="hash0",
            stroke_count=0,
            source_type="pdf_inbox",
            notebook_title="StageTest",
            vault=vault,
            router=llm,
        )
        assert c_ext == 2
        rubric_payload = stage_rubric(distilled[0], "oral_synthesis", None, llm)
        res, cleaned = stage_graphic("", "tikz", tmp_path / "g", "back", cfg)
        svg_p, png_p, _ = stage_audit(res, cleaned, "tikz", tmp_path / "g", "back", cfg, llm, max_attempts=1)
        assert svg_p is None and png_p is None

        card_id = stage_persist_card(
            {
                "id": "card-stage-1",
                "concept_id": distilled[0]["concept_id"],
                "archetype": "oral_synthesis",
                "language": "en",
                "title": rubric_payload["title"],
                "prompt_latex": rubric_payload["prompt_latex"],
                "formal_synthesis_latex": rubric_payload["formal_synthesis_latex"],
                "atomic_rubric": rubric_payload["atomic_rubric"],
                "glossary_terms": ["entropy"],
                "status": "active",
                "scheduled_release_date": "2026-12-12",
            },
            vault,
        )
        assert card_id == "card-stage-1"
    finally:
        vault.close()


def test_cnote_zip_helper_smoke(tmp_path: Path) -> None:
    # Ensure zip smoke sanity doesn't regress
    zpath = tmp_path / "dummy.cnote"
    with zipfile.ZipFile(zpath, "w") as zf:
        zf.writestr("0.cpage", '{"strokeCountBeforeSaving": 0}')
    assert zipfile.is_zipfile(zpath)
