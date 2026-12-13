"""End-to-end tests for Kandly Studio backend: Delta Ops, .cnote/PDF import, Obsidian/PDF materializer, Git Time Machine, Cognitive Lasso & Search."""

from __future__ import annotations

import base64
import json
import struct
import zipfile
from pathlib import Path
from typing import Any

import pymupdf as fitz
from fastapi.testclient import TestClient
from studio_worker.adapters.collanote_importer import import_cnote_to_studio
from studio_worker.adapters.obsidian_pdf_materializer import materialize_notebook
from studio_worker.adapters.vault_git import VaultTimeMachine
from studio_worker.adapters.vault_sqlite import VaultRepository
from studio_worker.config import (
    AppConfig,
    NotificationsConfig,
    PathsConfig,
    SourcesConfig,
    StudyConfig,
)
from studio_worker.entrypoints.api import create_app
from studio_worker.services.vault_daemon import scan_and_ingest_readings_once


def _encode_varint(val: int) -> bytes:
    out = bytearray()
    while True:
        b = val & 0x7F
        val >>= 7
        if val:
            out.append(b | 0x80)
        else:
            out.append(b)
            break
    return bytes(out)


def _pb_bytes(field_num: int, data: bytes) -> bytes:
    return _encode_varint((field_num << 3) | 2) + _encode_varint(len(data)) + data


def _pb_float(field_num: int, val: float) -> bytes:
    return _encode_varint((field_num << 3) | 5) + struct.pack("<f", val)


def _pb_double(field_num: int, val: float) -> bytes:
    return _encode_varint((field_num << 3) | 1) + struct.pack("<d", val)


def _pb_varint(field_num: int, val: int) -> bytes:
    return _encode_varint((field_num << 3) | 0) + _encode_varint(val)


def _make_synthetic_cnote(path: Path, with_pdf: bool = True) -> Path:
    """Create a realistic .cnote ZIP archive with Protobuf _dkDrawing strokes and optional PDF."""
    pdf_b64_list: list[str] = []
    if with_pdf:
        pdf = fitz.open()
        pg = pdf.new_page(width=612, height=792)
        pg.insert_text((72, 100), "Hamiltonian Mechanics Lecture 1")
        pdf_bytes = pdf.tobytes()
        pdf.close()
        pdf_b64_list.append(base64.b64encode(pdf_bytes).decode("ascii"))

    # Build a Protobuf stroke matching decode_dk_drawing wire format
    color_pb = _pb_float(1, 0.9) + _pb_float(2, 0.36) + _pb_float(3, 0.0) + _pb_float(4, 1.0)
    brush_pb = _pb_float(1, 4.0) + _pb_bytes(2, color_pb) + _pb_varint(3, 1)
    pt1 = _pb_float(1, 100.0) + _pb_float(2, 200.0) + _pb_float(3, 4.2) + _pb_double(4, 1.5)
    pt2 = _pb_float(1, 300.0) + _pb_float(2, 240.0) + _pb_float(3, 3.8) + _pb_double(4, 1.7)
    stroke_pb = (
        _pb_bytes(1, b"stroke-cnote-001")
        + _pb_bytes(2, pt1)
        + _pb_bytes(2, pt2)
        + _pb_bytes(3, brush_pb)
    )
    top_pb = _pb_bytes(1, stroke_pb)
    dk_b64 = base64.b64encode(top_pb).decode("ascii")

    meta = {
        "id": "cnote-1",
        "name": "Quantum Mechanics Notes",
        "size": [1050, 1485],
        "importedPdfDatas": pdf_b64_list,
    }
    page0 = {
        "id": "p0",
        "strokeCountBeforeSaving": 1,
        "_dkDrawing": [dk_b64],
    }
    with zipfile.ZipFile(path, "w") as zf:
        zf.writestr("note without pdf.cnote", json.dumps(meta))
        zf.writestr("0.cpage", json.dumps(page0))
    return path


class _StudioStubRouter:
    def has_ready_model(self, role: str) -> bool:
        return True

    def complete_json(self, role: str, system_prompt: str, user_prompt: str) -> dict[str, Any]:
        return {"code": ""}

    def inspect_image_json(
        self, role: str, image_path: Path, system_prompt: str, user_prompt: str
    ) -> dict[str, Any]:
        if "Audit this handwritten derivation" in user_prompt:
            return {
                "verdict": "boundary_missing",
                "marginal_note": "Especifica que la función de onda decae en el infinito.",
                "socratic_question": "¿Por qué se anula el término de frontera al integrar por partes?",
                "missing_hypotheses": ["Decaimiento en el infinito"],
            }
        if "Extract the core concept" in user_prompt:
            return {
                "concept_title": "Operador Hermítico en Mecánica Cuántica",
                "summary_latex": r"$\langle \psi | \hat{H} \phi \rangle = \langle \hat{H} \psi | \phi \rangle$",
                "importance_score": 0.92,
                "cards": [
                    {
                        "title": "Hermiticidad y Valores Propios Reales",
                        "archetype": "hypothesis_breaker",
                        "prompt_latex": "¿Qué falla si el Hamiltoniano pierde hermiticidad en la frontera?",
                        "formal_synthesis_latex": "La conservación de probabilidad unitaria se rompe.",
                        "glossary_terms": ["hermítico", "Hamiltoniano"],
                        "atomic_rubric": {
                            "propositions": [
                                {
                                    "id": "p1",
                                    "statement": "Autovalores dejan de ser necesariamente reales",
                                    "required": True,
                                    "weight": 0.6,
                                }
                            ],
                            "common_misconception": "Confundir operador simétrico con autoadjunto",
                        },
                    }
                ],
            }
        return {"latex": r"\hat{H}\ket{\psi} = E\ket{\psi}", "confidence": 0.95}

    def transcribe_audio(self, audio_path: Path, glossary_terms: list[str] | None = None) -> str:
        return ""

    def embed_texts(self, texts: list[str], role: str = "embeddings") -> list[list[float]]:
        # Deterministic 4-dim vector encoding keyword cues for offline test
        out: list[list[float]] = []
        for t in texts:
            low = t.lower()
            out.append(
                [
                    1.0 if ("hermit" in low or "hamilton" in low or "cuánt" in low) else 0.1,
                    1.0 if ("stokes" in low or "variedad" in low) else 0.1,
                    0.5,
                    0.2,
                ]
            )
        return out


def _make_cfg(tmp_path: Path) -> AppConfig:
    vault_dir = tmp_path / "vault"
    return AppConfig(
        repo_root=tmp_path,
        sources=SourcesConfig(collanote_dir=tmp_path / "cnote", inbox_pdfs_dir=tmp_path / "inbox_pdfs"),
        study=StudyConfig(max_new_cards_per_day=10, interleaving_ratio=0.25, target_retention=0.90),
        paths=PathsConfig(
            vault_dir=vault_dir,
            core_styles_dir=tmp_path / "core_styles",
            state_db=vault_dir / ".state.sqlite",
        ),
        notifications=NotificationsConfig(),
    )


def test_cnote_importer_and_vector_pdf_materializer(tmp_path: Path) -> None:
    cfg = _make_cfg(tmp_path)
    cnote_file = _make_synthetic_cnote(tmp_path / "Quantum Mechanics Notes.cnote", with_pdf=True)
    vault = VaultRepository(cfg.paths.vault_dir)
    try:
        res = import_cnote_to_studio(cnote_file, vault, commit_time_machine=True)
        assert res["imported_pages"] == 1
        assert res["imported_strokes"] == 1
        assert res["has_pdf_background"] is True
        assert res["snapshot_commit"] is not None

        nb = res["notebook"]
        assert nb["subject_area"] == "physics"
        assert len(nb["pages"]) == 1
        p0 = nb["pages"][0]
        assert p0["page_width"] == 816.0
        assert p0["page_height"] == 1056.0
        assert len(p0["strokes"]) == 1
        # Coordinates cleanly scaled inside US Letter bounds
        for pt in p0["strokes"][0]["points"]:
            assert 0.0 <= pt["x"] <= 816.0
            assert 0.0 <= pt["y"] <= 1056.0

        # Verify generated US Letter vector PDF
        pdf_path = Path(res["materialized"]["pdf"])
        assert pdf_path.exists()
        with fitz.open(pdf_path) as doc:
            assert doc.page_count == 1
            assert abs(doc[0].rect.width - 612.0) < 1.0
            assert abs(doc[0].rect.height - 792.0) < 1.0

        # Verify isolated Git repo exists INSIDE vault/
        tm = VaultTimeMachine(cfg.paths.vault_dir)
        assert tm.is_initialized is True
        assert len(tm.list_history(limit=10)) >= 2
    finally:
        vault.close()


def test_delta_ops_idempotency_obsidian_wiki_and_time_machine_restore(tmp_path: Path) -> None:
    cfg = _make_cfg(tmp_path)
    client = TestClient(create_app(cfg=cfg, router=_StudioStubRouter()))

    # 1. Create native US Letter notebook
    r_create = client.post(
        "/notebooks",
        json={
            "title": "Electrodinámica Cuántica",
            "subject_area": "physics",
            "language": "es",
            "default_template": "cornell",
            "initial_pages": 2,
        },
    )
    assert r_create.status_code == 200
    nb = r_create.json()
    nb_id = nb["id"]
    p0_id = nb["pages"][0]["id"]
    p1_id = nb["pages"][1]["id"]

    # 2. Push delta ops (stroke + LaTeX + Definition callout + SVG object) with snapshot
    op_payload = {
        "ops": [
            {
                "client_op_id": "op-stroke-1",
                "page_id": p0_id,
                "op_type": "add_stroke",
                "payload": {
                    "stroke": {
                        "id": "st-1",
                        "tool": "fountain_pen",
                        "color": 0xFF1A1816,
                        "base_width": 2.8,
                        "points": [
                            {"x": 100.0, "y": 150.0, "p": 1.0, "t": 100, "audio_ms": 1200},
                            {"x": 220.0, "y": 155.0, "p": 1.2, "t": 140, "audio_ms": 1240},
                            {"x": 310.0, "y": 165.0, "p": 0.9, "t": 180, "audio_ms": 1280},
                        ],
                    }
                },
            },
            {
                "client_op_id": "op-latex-1",
                "page_id": p0_id,
                "op_type": "upsert_object",
                "payload": {
                    "object": {
                        "id": "obj-latex-1",
                        "object_type": "latex",
                        "x": 90.0,
                        "y": 240.0,
                        "width": 320.0,
                        "height": 64.0,
                        "data": {"latex": r"\hat{H}\ket{\psi} = E\ket{\psi}"},
                    }
                },
            },
            {
                "client_op_id": "op-text-1",
                "page_id": p0_id,
                "op_type": "upsert_object",
                "payload": {
                    "object": {
                        "id": "obj-def-1",
                        "object_type": "text",
                        "x": 90.0,
                        "y": 320.0,
                        "width": 400.0,
                        "height": 70.0,
                        "data": {"text": "Definición: Operador Hermítico en Mecánica Cuántica"},
                    }
                },
            },
            {
                "client_op_id": "op-svg-1",
                "page_id": p0_id,
                "op_type": "upsert_object",
                "payload": {
                    "object": {
                        "id": "obj-svg-1",
                        "object_type": "svg_graphic",
                        "x": 450.0,
                        "y": 220.0,
                        "width": 240.0,
                        "height": 180.0,
                        "data": {
                            "filename": "phase_diagram.svg",
                            "svg_content": '<svg xmlns="http://www.w3.org/2000/svg" width="100" height="100"><circle cx="50" cy="50" r="40" fill="#E65C00"/></svg>',
                        },
                    }
                },
            },
        ],
        "auto_materialize": True,
        "create_snapshot": True,
        "snapshot_message": "study: added Hamiltonian derivation",
    }
    r_push1 = client.post(f"/notebooks/{nb_id}/ops", json=op_payload)
    assert r_push1.status_code == 200
    assert r_push1.json()["applied_count"] == 4
    assert r_push1.json()["skipped_duplicates"] == 0
    good_commit = r_push1.json()["snapshot_commit"]
    assert good_commit is not None

    # Idempotency check: pushing exact same ops again must apply 0 and skip 4!
    r_push_dup = client.post(f"/notebooks/{nb_id}/ops", json=op_payload)
    assert r_push_dup.status_code == 200
    assert r_push_dup.json()["applied_count"] == 0
    assert r_push_dup.json()["skipped_duplicates"] == 4

    # 3. Cognitive Lasso: Audit proof + Distill FSRS cards with exact anchor bbox
    fake_png_b64 = base64.b64encode(b"\x89PNG\r\n\x1a\nfake").decode("ascii")
    r_audit = client.post(
        "/lasso/audit-proof",
        json={
            "notebook_id": nb_id,
            "page_id": p0_id,
            "anchor_bbox": {"x": 80, "y": 120, "width": 280, "height": 120},
            "image_base64": fake_png_b64,
            "language": "es",
        },
    )
    assert r_audit.status_code == 200
    assert r_audit.json()["verdict"] == "boundary_missing"

    r_distill = client.post(
        "/lasso/distill-cards",
        json={
            "notebook_id": nb_id,
            "page_id": p0_id,
            "page_index": 0,
            "anchor_bbox": {"x": 80, "y": 120, "width": 280, "height": 120},
            "image_base64": fake_png_b64,
            "subject_area": "physics",
            "language": "es",
        },
    )
    assert r_distill.status_code == 200
    assert len(r_distill.json()["card_ids"]) == 1

    # Verify bidirectional anchors & CardDto origin fields
    r_anchors = client.get(f"/notebooks/{nb_id}/anchors")
    assert r_anchors.status_code == 200
    anchors = r_anchors.json()["anchors"]
    assert len(anchors) == 1
    assert anchors[0]["anchor_bbox"]["x"] == 80.0
    assert anchors[0]["page_index"] == 0

    r_cards = client.get("/cards")
    assert r_cards.status_code == 200
    card0 = r_cards.json()["cards"][0]
    assert card0["notebook_id"] == nb_id
    assert card0["page_index"] == 0
    assert card0["anchor_bbox_json"]["width"] == 280.0

    # Verify Obsidian Markdown & Atomic concept backlinks
    vault = VaultRepository(cfg.paths.vault_dir)
    mat = materialize_notebook(vault, nb_id, generate_pdf=True)
    vault.close()
    md_text = Path(mat["markdown"]).read_text(encoding="utf-8")
    assert "[[Operador Hermítico en Mecánica Cuántica]]" in md_text
    assert "> [!note] Definición" in md_text
    assert "![[phase_diagram.svg]]" in md_text
    concept_file = cfg.paths.vault_dir / "concepts" / "Operador Hermítico en Mecánica Cuántica.md"
    assert concept_file.exists()
    assert "[[Electrodinámica Cuántica]]" in concept_file.read_text(encoding="utf-8")

    # 4. Semantic Search finds the handwritten page / concept
    r_search = client.get("/search/notebooks", params={"q": "Hermítico Hamiltoniano"})
    assert r_search.status_code == 200
    hits = r_search.json()["hits"]
    assert len(hits) >= 1
    assert hits[0]["notebook_id"] == nb_id

    # 5. Simulate accidental deletion of stroke on page 0, then restore page 0 via Git Time Machine!
    r_del = client.post(
        f"/notebooks/{nb_id}/ops",
        json={
            "ops": [
                {
                    "client_op_id": "op-del-stroke-1",
                    "page_id": p0_id,
                    "op_type": "delete_stroke",
                    "payload": {"stroke_id": "st-1"},
                }
            ],
            "auto_materialize": True,
            "create_snapshot": True,
            "snapshot_message": "oops: deleted stroke",
        },
    )
    assert r_del.status_code == 200
    assert len(client.get(f"/notebooks/{nb_id}").json()["pages"][0]["strokes"]) == 0

    # Also add a stroke on page 1 that must survive a single-page restore of page 0!
    client.post(
        f"/notebooks/{nb_id}/ops",
        json={
            "ops": [
                {
                    "client_op_id": "op-p1-keep",
                    "page_id": p1_id,
                    "op_type": "add_stroke",
                    "payload": {
                        "stroke": {
                            "id": "st-p1-keep",
                            "tool": "technical_pen",
                            "points": [{"x": 50.0, "y": 50.0, "p": 1.0}],
                        }
                    },
                }
            ],
            "auto_materialize": True,
            "create_snapshot": False,
        },
    )

    r_hist = client.get("/vault/history", params={"notebook_id": nb_id})
    assert r_hist.status_code == 200
    assert len(r_hist.json()["commits"]) >= 2

    r_restore = client.post(
        "/vault/restore",
        json={"commit_hash": good_commit, "notebook_id": nb_id, "page_index": 0},
    )
    assert r_restore.status_code == 200
    assert r_restore.json()["backup_commit"] is not None

    restored_nb = client.get(f"/notebooks/{nb_id}").json()
    assert len(restored_nb["pages"][0]["strokes"]) == 1
    assert restored_nb["pages"][0]["strokes"][0]["id"] == "st-1"
    # Page 1 stroke untouched!
    assert len(restored_nb["pages"][1]["strokes"]) == 1
    assert restored_nb["pages"][1]["strokes"][0]["id"] == "st-p1-keep"


def test_finder_reverse_flow_readings_daemon(tmp_path: Path) -> None:
    cfg = _make_cfg(tmp_path)
    readings_dir = cfg.paths.vault_dir / "notebooks" / "Physics" / "readings"
    readings_dir.mkdir(parents=True, exist_ok=True)

    sample_pdf = readings_dir / "Bell_Inequality_Paper.pdf"
    doc = fitz.open()
    p1 = doc.new_page(width=612, height=792)
    p1.insert_text((72, 90), "On the Einstein Podolsky Rosen Paradox")
    p2 = doc.new_page(width=612, height=792)
    p2.insert_text((72, 90), "CHSH inequality derivation")
    doc.save(str(sample_pdf))
    doc.close()

    vault = VaultRepository(cfg.paths.vault_dir)
    try:
        res1 = scan_and_ingest_readings_once(cfg, vault)
        assert res1["imported_count"] == 1
        assert res1["imported"][0]["subject_area"] == "physics"
        assert res1["imported"][0]["pages"] == 2

        # Second scan is idempotent (skips already registered PDF)
        res2 = scan_and_ingest_readings_once(cfg, vault)
        assert res2["imported_count"] == 0
        assert res2["skipped_existing"] == 1
    finally:
        vault.close()


def test_time_machine_preserves_concept_anchors_clean_git_and_restores_deleted_notebook(
    tmp_path: Path,
) -> None:
    cfg = _make_cfg(tmp_path)
    app = create_app(cfg=cfg, router=_StudioStubRouter())
    client = TestClient(app)

    nb_uuid = "11111111-2222-4333-8444-555555555555"
    p0_uuid = "aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee"
    r_create = client.post(
        "/notebooks",
        json={
            "notebook_id": nb_uuid,
            "initial_page_ids": [p0_uuid],
            "title": "Geometría Diferencial",
            "subject_area": "mathematics",
            "language": "es",
            "initial_pages": 1,
        },
    )
    assert r_create.status_code == 200
    assert r_create.json()["id"] == nb_uuid
    assert r_create.json()["pages"][0]["id"] == p0_uuid

    # Add a LaTeX object and duplicate page via page_insert carrying objects
    r_ops = client.post(
        f"/notebooks/{nb_uuid}/ops",
        json={
            "ops": [
                {
                    "client_op_id": "op-ltx-orig",
                    "page_id": p0_uuid,
                    "op_type": "upsert_object",
                    "payload": {
                        "object": {
                            "id": "obj-orig-1",
                            "object_type": "latex",
                            "x": 60.0,
                            "y": 80.0,
                            "width": 220.0,
                            "height": 60.0,
                            "data": {"latex": r"\nabla_X Y - \nabla_Y X = [X, Y]"},
                        }
                    },
                },
                {
                    "client_op_id": "op-dup-page",
                    "page_id": "bbbbbbbb-cccc-4ddd-8eee-ffffffffffff",
                    "op_type": "page_insert",
                    "payload": {
                        "page_id": "bbbbbbbb-cccc-4ddd-8eee-ffffffffffff",
                        "page_index": 1,
                        "orientation": "portrait",
                        "template": "dot_grid",
                        "strokes": [],
                        "objects": [
                            {
                                "id": "obj-dup-1",
                                "object_type": "latex",
                                "x": 60.0,
                                "y": 80.0,
                                "width": 220.0,
                                "height": 60.0,
                                "data": {"latex": r"\nabla_X Y - \nabla_Y X = [X, Y]"},
                            }
                        ],
                    },
                },
            ],
            "auto_materialize": True,
            "create_snapshot": True,
        },
    )
    assert r_ops.status_code == 200
    snap_commit = r_ops.json()["snapshot_commit"]
    assert snap_commit is not None

    # Duplicated page MUST preserve its LaTeX canvas object!
    nb_after_dup = client.get(f"/notebooks/{nb_uuid}").json()
    assert len(nb_after_dup["pages"]) == 2
    assert len(nb_after_dup["pages"][1]["objects"]) == 1
    assert nb_after_dup["pages"][1]["objects"][0]["data"]["latex"] == r"\nabla_X Y - \nabla_Y X = [X, Y]"

    # Distill anchored concept on page 0
    fake_png_b64 = base64.b64encode(b"\x89PNG\r\n\x1a\nfake").decode("ascii")
    r_distill = client.post(
        "/lasso/distill-cards",
        json={
            "notebook_id": nb_uuid,
            "page_id": p0_uuid,
            "page_index": 0,
            "anchor_bbox": {"x": 50, "y": 70, "width": 240, "height": 80},
            "image_base64": fake_png_b64,
            "subject_area": "mathematics",
            "language": "es",
        },
    )
    assert r_distill.status_code == 200

    # Reject invalid Git commit hashes (flag injection defense)
    r_bad = client.post(
        "/vault/restore",
        json={"commit_hash": "--force", "notebook_id": nb_uuid},
    )
    assert r_bad.status_code == 400

    # Full notebook restore MUST preserve concepts.page_id AND leave vault/.git working tree clean!
    r_rest = client.post(
        "/vault/restore",
        json={"commit_hash": snap_commit, "notebook_id": nb_uuid},
    )
    assert r_rest.status_code == 200

    vault = VaultRepository(cfg.paths.vault_dir)
    try:
        concepts = vault.list_concepts_for_notebook(nb_uuid)
        assert len(concepts) == 1
        assert concepts[0]["page_id"] == p0_uuid
    finally:
        vault.close()

    tm = VaultTimeMachine(cfg.paths.vault_dir)
    git_status = tm._run_git(["status", "--porcelain"]).stdout.strip()
    assert git_status == "", f"Vault Git working tree should be clean after restore, got: {git_status}"

    # Delete notebook completely, then restore it back from Time Machine!
    r_del_nb = client.delete(f"/notebooks/{nb_uuid}")
    assert r_del_nb.status_code == 200
    assert client.get(f"/notebooks/{nb_uuid}").status_code == 404

    r_revive = client.post(
        "/vault/restore",
        json={"commit_hash": snap_commit, "notebook_id": nb_uuid},
    )
    assert r_revive.status_code == 200
    revived = client.get(f"/notebooks/{nb_uuid}").json()
    assert revived["title"] == "Geometría Diferencial"
    assert len(revived["pages"]) == 2


def test_supabase_cloud_convergence_on_mac_wake(tmp_path: Path) -> None:
    from studio_worker.adapters.supabase_client import SupabaseSyncClient

    cfg = _make_cfg(tmp_path)
    vault = VaultRepository(cfg.paths.vault_dir)
    try:
        sync = SupabaseSyncClient(url="https://example.supabase.co", service_role_key="k", user_id="u1")
        cloud_nb_id = "22222222-3333-4444-8555-666666666666"
        cloud_pg_id = "77777777-8888-4999-8aaa-bbbbbbbbbbbb"

        res = sync.converge_remote_notebook_data(
            vault=vault,
            remote_notebooks=[
                {
                    "id": cloud_nb_id,
                    "title": "Apuntes Fuera de Casa",
                    "subject_area": "physics",
                    "language": "es",
                    "source_type": "kandly_native",
                    "default_template": "grid_fine",
                }
            ],
            remote_pages=[
                {
                    "id": cloud_pg_id,
                    "notebook_id": cloud_nb_id,
                    "page_index": 0,
                    "orientation": "portrait",
                    "template": "grid_fine",
                }
            ],
            remote_ops=[
                {
                    "notebook_id": cloud_nb_id,
                    "page_id": cloud_pg_id,
                    "client_op_id": "cloud_op_1",
                    "op_type": "add_stroke",
                    "payload": {
                        "stroke": {
                            "id": "st-cloud-1",
                            "tool": "highlighter",
                            "color": 0xFFF2C94C,
                            "base_width": 4.0,
                            "points": [
                                {"x": 40.0, "y": 80.0, "p": 1.0},
                                {"x": 120.0, "y": 82.0, "p": 1.0},
                                {"x": 200.0, "y": 80.0, "p": 1.0},
                            ],
                        }
                    },
                }
            ],
            auto_materialize=True,
        )
        assert res["notebooks_created"] == 1
        assert res["pages_created"] == 1
        assert res["ops_applied"] == 1
        assert res["notebooks_materialized"] == 1

        # Push manifest includes Studio columns and objects
        manifest = sync.build_push_manifest(vault, target_user_id="u1")
        assert manifest["counts"]["notebooks"] == 1
        assert manifest["tables"]["notebooks"][0]["default_template"] == "grid_fine"
        assert manifest["tables"]["note_pages"][0]["template"] == "grid_fine"

        # Running convergence a second time is 100% idempotent
        res2 = sync.converge_remote_notebook_data(
            vault=vault,
            remote_notebooks=[{"id": cloud_nb_id, "title": "Apuntes Fuera de Casa"}],
            remote_pages=[{"id": cloud_pg_id, "notebook_id": cloud_nb_id, "page_index": 0}],
            remote_ops=[
                {
                    "notebook_id": cloud_nb_id,
                    "page_id": cloud_pg_id,
                    "client_op_id": "cloud_op_1",
                    "op_type": "add_stroke",
                    "payload": {"stroke": {"id": "st-cloud-1", "points": []}},
                }
            ],
            auto_materialize=False,
        )
        assert res2["ops_applied"] == 0
        assert res2["ops_skipped"] == 1
    finally:
        vault.close()


def test_page_id_pdf_background_survives_page_insert_and_reorder(tmp_path: Path) -> None:
    cfg = _make_cfg(tmp_path)
    app = create_app(cfg=cfg, router=_StudioStubRouter())
    client = TestClient(app)

    # Create a 2-page PDF and import via API
    pdf = fitz.open()
    p0 = pdf.new_page(width=612, height=792)
    p0.insert_text((72, 100), "First Slide Stokes Theorem")
    p1 = pdf.new_page(width=612, height=792)
    p1.insert_text((72, 100), "Second Slide Divergence Theorem")
    pdf_bytes = pdf.tobytes()
    pdf.close()

    r_imp = client.post(
        "/notebooks/import-pdf",
        json={
            "pdf_base64": base64.b64encode(pdf_bytes).decode("ascii"),
            "filename": "VectorCalculus.pdf",
            "subject_area": "mathematics",
            "language": "en",
        },
    )
    assert r_imp.status_code == 200
    nb = r_imp.json()
    nb_id = nb["id"]
    pdf_page0_id = nb["pages"][0]["id"]
    pdf_page1_id = nb["pages"][1]["id"]

    # Insert a blank US Letter page at index 0 -> shifts PDF pages to indices 1 & 2
    blank_page_id = "cccccccc-dddd-4eee-8fff-000000000001"
    r_ins = client.post(
        f"/notebooks/{nb_id}/ops",
        json={
            "ops": [
                {
                    "client_op_id": "op-insert-blank-front",
                    "page_id": blank_page_id,
                    "op_type": "page_insert",
                    "payload": {
                        "page_id": blank_page_id,
                        "page_index": 0,
                        "orientation": "portrait",
                        "template": "dot_grid",
                    },
                }
            ],
            "auto_materialize": False,
        },
    )
    assert r_ins.status_code == 200

    # Page-ID route resolves the exact PDF backgrounds regardless of shifted pageIndex
    r_bg0 = client.get(f"/notebooks/{nb_id}/pages/{pdf_page0_id}/pdf-background")
    assert r_bg0.status_code == 200
    assert r_bg0.content.startswith(b"\x89PNG")

    r_bg1 = client.get(f"/notebooks/{nb_id}/pages/{pdf_page1_id}/pdf-background")
    assert r_bg1.status_code == 200
    assert r_bg1.content.startswith(b"\x89PNG")

    # Blank inserted page has no PDF background -> 404
    r_blank = client.get(f"/notebooks/{nb_id}/pages/{blank_page_id}/pdf-background")
    assert r_blank.status_code == 404


def test_active_768d_page_indexing_on_pdf_import_ops_and_backfill(tmp_path: Path) -> None:
    from studio_worker.services.semantic_search import reindex_all_notebooks

    cfg = _make_cfg(tmp_path)
    app = create_app(cfg=cfg, router=_StudioStubRouter())
    client = TestClient(app)

    # 1. PDF import via API automatically populates note_pages.embedding_json
    pdf = fitz.open()
    pg = pdf.new_page(width=612, height=792)
    pg.insert_text((72, 100), "Hamiltonian operator Hermitian eigenvalues")
    pdf_bytes = pdf.tobytes()
    pdf.close()

    r_imp = client.post(
        "/notebooks/import-pdf",
        json={
            "pdf_base64": base64.b64encode(pdf_bytes).decode("ascii"),
            "filename": "QuantumNotes.pdf",
            "subject_area": "physics",
        },
    )
    assert r_imp.status_code == 200
    pdf_page_id = r_imp.json()["pages"][0]["id"]

    vault = VaultRepository(cfg.paths.vault_dir)
    try:
        rows = {str(r["page_id"]): r for r in vault.list_searchable_pages()}
        assert rows[pdf_page_id]["embedding_json"] is not None
        emb_pdf = json.loads(str(rows[pdf_page_id]["embedding_json"]))
        assert len(emb_pdf) == 4
        assert emb_pdf[0] == 1.0
    finally:
        vault.close()

    # 2. push_notebook_ops with text/latex/ocr_markdown populates embedding_json automatically
    r_nb = client.post(
        "/notebooks",
        json={"title": "Variedades", "subject_area": "mathematics", "initial_pages": 1},
    )
    assert r_nb.status_code == 200
    nb_id = r_nb.json()["id"]
    pg_id = r_nb.json()["pages"][0]["id"]

    r_ops = client.post(
        f"/notebooks/{nb_id}/ops",
        json={
            "ops": [
                {
                    "client_op_id": "op-stokes-latex",
                    "page_id": pg_id,
                    "op_type": "upsert_object",
                    "payload": {
                        "object": {
                            "id": "obj-stokes-1",
                            "object_type": "latex",
                            "x": 80.0,
                            "y": 100.0,
                            "width": 260.0,
                            "height": 60.0,
                            "data": {"latex": r"\int_{\partial M} \omega = \int_M d\omega \text{ Stokes variedad}"},
                        }
                    },
                }
            ],
            "auto_materialize": False,
        },
    )
    assert r_ops.status_code == 200

    vault = VaultRepository(cfg.paths.vault_dir)
    try:
        rows2 = {str(r["page_id"]): r for r in vault.list_searchable_pages()}
        assert rows2[pg_id]["embedding_json"] is not None
        emb_pg = json.loads(str(rows2[pg_id]["embedding_json"]))
        assert emb_pg[1] == 1.0

        # 3. Backfill reindex_all_notebooks reindexes cleanly & tolerates failing/offline router
        summary = reindex_all_notebooks(vault=vault, router=_StudioStubRouter())
        assert summary["pages_scanned"] == 2
        assert summary["pages_indexed"] == 2
        assert summary["embeddings_computed"] == 2

        class _FailingRouter(_StudioStubRouter):
            def embed_texts(self, texts: list[str], role: str = "embeddings") -> list[list[float]]:
                raise RuntimeError("Offline")

        offline_summary = reindex_all_notebooks(vault=vault, router=_FailingRouter())
        assert offline_summary["pages_indexed"] == 2
        assert offline_summary["embeddings_computed"] == 0
    finally:
        vault.close()

    # 4. Deleting the last text/LaTeX object clears stale embedding_json cleanly
    r_del = client.post(
        f"/notebooks/{nb_id}/ops",
        json={
            "ops": [
                {
                    "client_op_id": "op-stokes-del",
                    "page_id": pg_id,
                    "op_type": "delete_object",
                    "payload": {"object_id": "obj-stokes-1"},
                }
            ],
            "auto_materialize": False,
        },
    )
    assert r_del.status_code == 200
    vault = VaultRepository(cfg.paths.vault_dir)
    try:
        rows3 = {str(r["page_id"]): r for r in vault.list_searchable_pages()}
        assert rows3[pg_id]["embedding_json"] is None
    finally:
        vault.close()


