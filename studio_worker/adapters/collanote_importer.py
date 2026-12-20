"""Native importers for CollaNote (.cnote) and PDF files into Kandly Studio US Letter notebooks."""

from __future__ import annotations

import base64
import contextlib
import json
import shutil
import uuid
import zipfile
from pathlib import Path
from typing import Any

from studio_worker.adapters.collanote_reader import (
    Stroke,
    decode_dk_drawing,
    read_cnote_metadata,
    sorted_cpage_names,
)
from studio_worker.adapters.llm_router import LlmPort
from studio_worker.adapters.obsidian_pdf_materializer import (
    materialize_notebook,
    notebook_vault_dir,
    safe_fs_name,
)
from studio_worker.adapters.vault_git import VaultTimeMachine
from studio_worker.adapters.vault_sqlite import VaultRepository
from studio_worker.domain.notebook_models import (
    LETTER_LANDSCAPE_HEIGHT,
    LETTER_LANDSCAPE_WIDTH,
    LETTER_PORTRAIT_HEIGHT,
    LETTER_PORTRAIT_WIDTH,
)
from studio_worker.services.semantic_search import index_page_for_search


def infer_subject_and_language(name: str) -> tuple[str, str]:
    low = name.lower()
    if any(k in low for k in ("quant", "phys", "fís", "fis", "mech", "elect", "thermo", "optic")):
        subj = "physics"
    elif any(k in low for k in ("comp", "algo", "prog", "ml", "ai", "system", "data", "auto")):
        subj = "computer_science"
    elif any(k in low for k in ("math", "mat", "pde", "calc", "geom", "alg", "anál", "anal", "métod", "metod", "complej")):
        subj = "mathematics"
    else:
        subj = "interdisciplinary"

    lang = (
        "es"
        if any(k in low for k in ("anál", "anal", "métod", "metod", "fís", "fis", "examen", "cuaderno", "apunte", "cálc", "álgeb"))
        else "en"
    )
    return subj, lang


def _rgba_float_to_argb_int(r: float, g: float, b: float, a: float) -> int:
    ai = max(0, min(255, int(round(a * 255))))
    ri = max(0, min(255, int(round(r * 255))))
    gi = max(0, min(255, int(round(g * 255))))
    bi = max(0, min(255, int(round(b * 255))))
    return (ai << 24) | (ri << 16) | (gi << 8) | bi


def _convert_cnote_stroke_to_kandly(
    st: Stroke,
    scale: float,
    offset_x: float,
    offset_y: float,
) -> dict[str, Any]:
    tool = "highlighter" if st.style.is_highlighter else "fountain_pen"
    argb = _rgba_float_to_argb_int(
        st.style.r,
        st.style.g,
        st.style.b,
        1.0 if tool == "highlighter" else st.style.a,
    )
    base_w = max(1.0, float(st.style.base_width) * scale)
    pts: list[dict[str, Any]] = []
    for pt in st.points:
        p_ratio = max(0.35, min(2.0, float(pt.width) / max(0.5, float(st.style.base_width))))
        pts.append(
            {
                "x": round(float(pt.x) * scale + offset_x, 2),
                "y": round(float(pt.y) * scale + offset_y, 2),
                "p": round(p_ratio, 3),
                "tilt": 0.0,
                "t": int(round(float(pt.timestamp) * 1000.0)),
            }
        )
    return {
        "id": st.uuid or str(uuid.uuid4()),
        "tool": tool,
        "color": argb,
        "base_width": round(base_w, 2),
        "opacity": round(min(0.4, max(0.15, float(st.style.a))) if tool == "highlighter" else 1.0, 3),
        "is_straight_line": False,
        "points": pts,
    }


def _extract_imported_pdf_bytes(meta: dict[str, Any]) -> bytes | None:
    imp = meta.get("importedPdfDatas")
    if not isinstance(imp, list):
        return None
    for entry in imp:
        raw_b64: str | None = None
        if isinstance(entry, str):
            raw_b64 = entry
        elif isinstance(entry, dict):
            raw_b64 = entry.get("data") or entry.get("pdfData")
        if raw_b64:
            try:
                decoded = base64.b64decode(raw_b64)
                if decoded.startswith(b"%PDF"):
                    return decoded
            except Exception:
                continue
    return None


def import_cnote_to_studio(
    cnote_path: Path,
    vault: VaultRepository,
    title: str | None = None,
    subject_area: str | None = None,
    language: str | None = None,
    commit_time_machine: bool = True,
) -> dict[str, Any]:
    """Import a CollaNote (.cnote) ZIP archive into a native US Letter Kandly Studio notebook."""
    src = Path(cnote_path).resolve()
    if not src.exists() or not zipfile.is_zipfile(src):
        raise FileNotFoundError(f"Invalid or missing .cnote archive: {src}")

    with zipfile.ZipFile(src, "r") as zf:
        meta = read_cnote_metadata(zf)
        cpage_names = sorted_cpage_names(zf.namelist())
        resolved_title = title or str(meta.get("name") or src.stem).strip() or src.stem
        inf_subject, inf_lang = infer_subject_and_language(resolved_title)
        resolved_subject = subject_area or inf_subject
        resolved_lang = language or inf_lang

        size = meta.get("size") or [1050.0, 1485.0]
        src_w = max(1.0, float(size[0]))
        src_h = max(1.0, float(size[1]))
        is_landscape = src_w > src_h
        orientation = "landscape" if is_landscape else "portrait"
        target_w = LETTER_LANDSCAPE_WIDTH if is_landscape else LETTER_PORTRAIT_WIDTH
        target_h = LETTER_LANDSCAPE_HEIGHT if is_landscape else LETTER_PORTRAIT_HEIGHT

        # Uniform fit-and-center transform onto exact US Letter dimensions
        scale = min(target_w / src_w, target_h / src_h)
        offset_x = (target_w - src_w * scale) * 0.5
        offset_y = (target_h - src_h * scale) * 0.5

        nb_doc = vault.create_studio_notebook(
            title=resolved_title,
            subject_area=resolved_subject,
            language=resolved_lang,
            source_type="collanote",
            source_path=f"cnote_import://{src.name}/{uuid.uuid4().hex[:8]}",
            default_template="blank",
            initial_pages=0,
            orientation=orientation,
        )
        nb_id = str(nb_doc["id"])

        nb_dir = notebook_vault_dir(vault.vault_dir, resolved_subject, resolved_title)
        assets_dir = nb_dir / "assets"
        assets_dir.mkdir(parents=True, exist_ok=True)

        # Extract embedded PDF background if present
        pdf_rel_path: str | None = None
        pdf_page_count = 0
        pdf_bytes = _extract_imported_pdf_bytes(meta)
        if pdf_bytes:
            pdf_out = assets_dir / "imported_source.pdf"
            pdf_out.write_bytes(pdf_bytes)
            pdf_rel_path = str(pdf_out.relative_to(vault.vault_dir))
            try:
                import pymupdf as fitz

                with fitz.open(stream=pdf_bytes, filetype="pdf") as pdf_doc:
                    pdf_page_count = pdf_doc.page_count
            except Exception:
                pdf_page_count = 0

        total_strokes = 0
        for idx, cpage_name in enumerate(cpage_names):
            page_json = json.loads(zf.read(cpage_name).decode("utf-8"))
            raw_strokes = decode_dk_drawing(page_json.get("_dkDrawing", []))
            converted = [
                _convert_cnote_stroke_to_kandly(st, scale=scale, offset_x=offset_x, offset_y=offset_y)
                for st in raw_strokes
            ]
            total_strokes += len(converted)

            has_pdf_bg = pdf_rel_path is not None and idx < pdf_page_count
            vault.upsert_studio_page(
                notebook_id=nb_id,
                page_index=idx,
                orientation=orientation,
                template="blank" if has_pdf_bg else "dot_grid",
                pdf_asset_path=pdf_rel_path if has_pdf_bg else None,
                pdf_page_index=idx if has_pdf_bg else None,
                strokes=converted,
            )

        if not cpage_names:
            vault.upsert_studio_page(
                notebook_id=nb_id,
                page_index=0,
                orientation=orientation,
                template="dot_grid",
                strokes=[],
            )

    materialized = materialize_notebook(vault, nb_id, generate_pdf=True)
    commit_hash: str | None = None
    if commit_time_machine:
        tm = VaultTimeMachine(vault.vault_dir)
        tm.ensure_initialized()
        commit = tm.snapshot(f"feat(import): CollaNote '{resolved_title}' ({len(cpage_names)} pages)")
        commit_hash = commit.commit_hash if commit else None

    full_doc = vault.get_studio_notebook(nb_id)
    assert full_doc is not None
    return {
        "notebook": full_doc,
        "imported_pages": len(cpage_names),
        "imported_strokes": total_strokes,
        "has_pdf_background": pdf_rel_path is not None,
        "materialized": materialized,
        "snapshot_commit": commit_hash,
    }


def import_pdf_to_studio(
    pdf_path: Path,
    vault: VaultRepository,
    title: str | None = None,
    subject_area: str | None = None,
    language: str | None = None,
    target_notebook_id: str | None = None,
    insert_after_page_index: int | None = None,
    source_type: str = "pdf_reading",
    commit_time_machine: bool = True,
    router: LlmPort | None = None,
) -> dict[str, Any]:
    """Import a PDF as a new US Letter Kandly notebook or insert its pages into an existing notebook."""
    src = Path(pdf_path).resolve()
    if not src.exists():
        raise FileNotFoundError(f"PDF not found: {src}")

    import pymupdf as fitz

    with fitz.open(src) as doc:
        page_count = doc.page_count
        page_meta_list: list[tuple[str, str]] = []
        for idx in range(page_count):
            pg = doc[idx]
            rect = pg.rect
            orient = "landscape" if rect.width > rect.height else "portrait"
            text = pg.get_text("text").strip()
            page_meta_list.append((orient, text))

    if target_notebook_id:
        existing = vault.get_studio_notebook(target_notebook_id)
        if existing is None:
            raise LookupError(f"Target notebook '{target_notebook_id}' not found")
        nb_id = target_notebook_id
        resolved_title = str(existing["title"])
        resolved_subject = str(existing["subject_area"])
        nb_dir = notebook_vault_dir(vault.vault_dir, resolved_subject, resolved_title)
        assets_dir = nb_dir / "assets"
        assets_dir.mkdir(parents=True, exist_ok=True)
        dest_pdf = assets_dir / f"{safe_fs_name(src.stem, 'inserted')}_{uuid.uuid4().hex[:6]}.pdf"
        shutil.copy2(src, dest_pdf)
        pdf_rel = str(dest_pdf.relative_to(vault.vault_dir))

        base_idx = (
            insert_after_page_index + 1
            if insert_after_page_index is not None
            else len(existing["pages"])
        )
        ops: list[dict[str, Any]] = []
        pages_to_index: list[tuple[str, str]] = []
        for i, (orient, ocr_txt) in enumerate(page_meta_list):
            new_pid = str(uuid.uuid4())
            clipped_ocr = ocr_txt[:4000]
            ops.append(
                {
                    "client_op_id": f"pdf_ins_{nb_id}_{uuid.uuid4().hex[:10]}",
                    "op_type": "page_insert",
                    "payload": {
                        "page_id": new_pid,
                        "page_index": base_idx + i,
                        "orientation": orient,
                        "template": "blank",
                        "pdf_asset_path": pdf_rel,
                        "pdf_page_index": i,
                        "ocr_markdown": clipped_ocr,
                    },
                }
            )
            if clipped_ocr.strip():
                pages_to_index.append((new_pid, clipped_ocr))
        vault.apply_notebook_ops(nb_id, ops)
        if router is not None:
            for pid, ocr_text in pages_to_index:
                with contextlib.suppress(Exception):
                    index_page_for_search(vault, pid, ocr_text, router=router)
    else:
        resolved_title = title or src.stem
        inf_subj, inf_lang = infer_subject_and_language(resolved_title)
        resolved_subject = subject_area or inf_subj
        resolved_lang = language or inf_lang

        # Avoid duplicate registration when called repeatedly by Finder daemon
        existing_nbs = vault.list_studio_notebooks()
        match_existing = next(
            (n for n in existing_nbs if str(n["source_path"]) == str(src)),
            None,
        )
        if match_existing is not None:
            doc_existing = vault.get_studio_notebook(str(match_existing["id"]))
            assert doc_existing is not None
            return {
                "notebook": doc_existing,
                "imported_pages": page_count,
                "already_registered": True,
            }

        first_orient = page_meta_list[0][0] if page_meta_list else "portrait"
        nb = vault.create_studio_notebook(
            title=resolved_title,
            subject_area=resolved_subject,
            language=resolved_lang,
            source_type=source_type,
            source_path=str(src),
            default_template="blank",
            initial_pages=0,
            orientation=first_orient,
        )
        nb_id = str(nb["id"])
        nb_dir = notebook_vault_dir(vault.vault_dir, resolved_subject, resolved_title)
        assets_dir = nb_dir / "assets"
        assets_dir.mkdir(parents=True, exist_ok=True)
        dest_pdf = assets_dir / f"{safe_fs_name(src.stem, 'reading')}.pdf"
        shutil.copy2(src, dest_pdf)
        pdf_rel = str(dest_pdf.relative_to(vault.vault_dir))

        for i, (orient, ocr_txt) in enumerate(page_meta_list):
            clipped_ocr = ocr_txt[:4000]
            pid = vault.upsert_studio_page(
                notebook_id=nb_id,
                page_index=i,
                orientation=orient,
                template="blank",
                pdf_asset_path=pdf_rel,
                pdf_page_index=i,
                strokes=[],
                ocr_markdown=clipped_ocr,
            )
            if router is not None and clipped_ocr.strip():
                with contextlib.suppress(Exception):
                    index_page_for_search(vault, pid, clipped_ocr, router=router)

    materialized = materialize_notebook(vault, nb_id, generate_pdf=True)
    commit_hash: str | None = None
    if commit_time_machine:
        tm = VaultTimeMachine(vault.vault_dir)
        tm.ensure_initialized()
        commit = tm.snapshot(f"feat(pdf): import '{resolved_title}' ({page_count} pages)")
        commit_hash = commit.commit_hash if commit else None

    full_doc = vault.get_studio_notebook(nb_id)
    assert full_doc is not None
    return {
        "notebook": full_doc,
        "imported_pages": page_count,
        "already_registered": False,
        "materialized": materialized,
        "snapshot_commit": commit_hash,
    }
