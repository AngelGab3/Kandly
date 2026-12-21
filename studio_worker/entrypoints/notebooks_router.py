"""FastAPI router for Kandly Studio Notebooks, Delta Ops Sync, .cnote/PDF Import, Cognitive Lasso, Search & Git Time Machine."""

from __future__ import annotations

import base64
import contextlib
import shutil
import tempfile
import threading
from pathlib import Path
from typing import Any

from fastapi import APIRouter, HTTPException, Query, Request
from fastapi.responses import FileResponse, Response

from studio_worker.adapters.collanote_importer import (
    import_cnote_to_studio,
    import_pdf_to_studio,
)
from studio_worker.adapters.llm_router import LlmPort
from studio_worker.adapters.obsidian_pdf_materializer import (
    materialize_notebook,
    notebook_vault_dir,
    safe_fs_name,
)
from studio_worker.adapters.vault_git import VaultTimeMachine
from studio_worker.adapters.vault_sqlite import VaultRepository
from studio_worker.config import AppConfig
from studio_worker.domain.notebook_models import (
    BatchDeleteRequest,
    BatchDeleteResponse,
    CreateFolderRequest,
    CreateNotebookRequest,
    FoldersListResponse,
    GenerateFlashcardsNowRequest,
    GenerateFlashcardsNowResponse,
    GenerateStructuredDocRequest,
    GenerateStructuredDocResponse,
    ImportCnoteRequest,
    ImportPdfRequest,
    LassoAuditRequest,
    LassoAuditResponse,
    LassoDistillRequest,
    LassoDistillResponse,
    LassoGraphicRequest,
    LassoGraphicResponse,
    NotebookAnchorsResponse,
    NotebookDocumentDto,
    NotebookFolderDto,
    NotebookSearchResponse,
    NotebooksListResponse,
    NotebookSummaryDto,
    PageAnchorMarkerDto,
    PullNotebookOpsResponse,
    PushNotebookOpsRequest,
    PushNotebookOpsResponse,
    UpdateFolderRequest,
    UpdateNotebookRequest,
    VaultCommitDto,
    VaultHistoryResponse,
    VaultRestoreRequest,
    VaultRestoreResponse,
    VaultSnapshotRequest,
)
from studio_worker.services.cognitive_lasso import (
    generate_flashcards_now,
    generate_structured_document,
    lasso_audit_proof,
    lasso_distill_cards,
    lasso_embed_graphic,
)
from studio_worker.services.semantic_search import (
    index_notebook_page_from_vault,
    search_notebooks_semantic,
)
from studio_worker.services.vault_daemon import scan_and_ingest_readings_once


def build_notebooks_router(
    cfg: AppConfig,
    router_llm: LlmPort,
    vault_lock: threading.Lock,
) -> APIRouter:
    api = APIRouter(tags=["Kandly Studio Notebooks"])

    def _open_vault() -> VaultRepository:
        return VaultRepository(cfg.paths.vault_dir)

    @api.get("/folders", response_model=FoldersListResponse)
    def list_folders() -> FoldersListResponse:
        with vault_lock:
            vault = _open_vault()
            try:
                rows = vault.list_folders()
            finally:
                vault.close()
        return FoldersListResponse(folders=[NotebookFolderDto(**r) for r in rows])

    @api.post("/folders", response_model=NotebookFolderDto)
    def create_folder(body: CreateFolderRequest) -> NotebookFolderDto:
        with vault_lock:
            vault = _open_vault()
            try:
                folder = vault.create_folder(
                    name=body.name,
                    subject_area=body.subject_area,
                    cover_color=body.cover_color,
                    include_in_flashcards=body.include_in_flashcards,
                    sort_order=body.sort_order,
                    folder_id=body.folder_id,
                )
            finally:
                vault.close()
        return NotebookFolderDto(**folder)

    @api.patch("/folders/{folder_id}", response_model=NotebookFolderDto)
    def update_folder(folder_id: str, body: UpdateFolderRequest) -> NotebookFolderDto:
        with vault_lock:
            vault = _open_vault()
            try:
                folder = vault.update_folder(
                    folder_id,
                    name=body.name,
                    subject_area=body.subject_area,
                    cover_color=body.cover_color,
                    include_in_flashcards=body.include_in_flashcards,
                    sort_order=body.sort_order,
                )
            finally:
                vault.close()
        if folder is None:
            raise HTTPException(status_code=404, detail="Folder not found")
        return NotebookFolderDto(**folder)

    @api.delete("/folders/{folder_id}")
    def delete_folder(folder_id: str) -> dict[str, Any]:
        with vault_lock:
            vault = _open_vault()
            try:
                ok = vault.delete_folder(folder_id)
            finally:
                vault.close()
        if not ok:
            raise HTTPException(status_code=404, detail="Folder not found")
        return {"ok": True, "deleted_folder_id": folder_id}

    @api.get("/notebooks", response_model=NotebooksListResponse)
    def list_notebooks(subject: str | None = Query(default=None)) -> NotebooksListResponse:
        with vault_lock:
            vault = _open_vault()
            try:
                rows = vault.list_studio_notebooks(subject_area=subject)
            finally:
                vault.close()
        return NotebooksListResponse(notebooks=[NotebookSummaryDto(**r) for r in rows])

    @api.post("/notebooks", response_model=NotebookDocumentDto)
    def create_notebook(body: CreateNotebookRequest) -> NotebookDocumentDto:
        with vault_lock:
            vault = _open_vault()
            try:
                doc = vault.create_studio_notebook(
                    title=body.title,
                    subject_area=body.subject_area,
                    language=body.language,
                    folder_id=body.folder_id,
                    folder_name=body.folder_name,
                    cover_color=body.cover_color,
                    cover_style=body.cover_style,
                    include_in_flashcards=body.include_in_flashcards,
                    default_template=body.default_template,
                    initial_pages=body.initial_pages,
                    orientation=body.orientation,
                    notebook_id=body.notebook_id,
                    initial_page_ids=body.initial_page_ids,
                )
                materialize_notebook(vault, str(doc["id"]), generate_pdf=True)
                tm = VaultTimeMachine(cfg.paths.vault_dir)
                tm.ensure_initialized()
                tm.snapshot(f"feat(notebook): create '{body.title}'")
            finally:
                vault.close()
        return NotebookDocumentDto(**doc)

    @api.get("/notebooks/{notebook_id}", response_model=NotebookDocumentDto)
    def get_notebook(notebook_id: str) -> NotebookDocumentDto:
        with vault_lock:
            vault = _open_vault()
            try:
                doc = vault.get_studio_notebook(notebook_id)
            finally:
                vault.close()
        if doc is None:
            raise HTTPException(status_code=404, detail="Notebook not found")
        return NotebookDocumentDto(**doc)

    @api.patch("/notebooks/{notebook_id}", response_model=NotebookDocumentDto)
    def update_notebook(notebook_id: str, body: UpdateNotebookRequest) -> NotebookDocumentDto:
        with vault_lock:
            vault = _open_vault()
            try:
                doc = vault.update_studio_notebook(
                    notebook_id,
                    title=body.title,
                    subject_area=body.subject_area,
                    folder_id=body.folder_id,
                    clear_folder=body.clear_folder,
                    folder_name=body.folder_name,
                    cover_color=body.cover_color,
                    cover_style=body.cover_style,
                    include_in_flashcards=body.include_in_flashcards,
                    structured_doc_markdown=body.structured_doc_markdown,
                )
            finally:
                vault.close()
        if doc is None:
            raise HTTPException(status_code=404, detail="Notebook not found")
        return NotebookDocumentDto(**doc)

    @api.post("/notebooks/batch-delete", response_model=BatchDeleteResponse)
    def batch_delete_notebooks(body: BatchDeleteRequest) -> BatchDeleteResponse:
        if not body.ids:
            return BatchDeleteResponse(ok=True, deleted_count=0, deleted_ids=[])
        deleted: list[str] = []
        backup_hash: str | None = None
        with vault_lock:
            vault = _open_vault()
            try:
                tm = VaultTimeMachine(cfg.paths.vault_dir)
                tm.ensure_initialized()
                backup = tm.snapshot(f"backup(batch-delete): before deleting {len(body.ids)} notebook(s)")
                backup_hash = backup.commit_hash if backup else None
                if backup_hash is None:
                    latest = tm.list_history(limit=1)
                    backup_hash = latest[0].commit_hash if latest else None
                for nb_id in body.ids:
                    doc = vault.get_studio_notebook(nb_id)
                    if doc is None:
                        continue
                    nb_dir = notebook_vault_dir(cfg.paths.vault_dir, doc["subject_area"], doc["title"])
                    if vault.delete_studio_notebook(nb_id):
                        deleted.append(nb_id)
                        if nb_dir.exists() and nb_dir.resolve().is_relative_to(cfg.paths.vault_dir.resolve()):
                            shutil.rmtree(nb_dir)
                if deleted:
                    tm.snapshot(f"chore(batch-delete): removed {len(deleted)} notebook(s)")
            finally:
                vault.close()
        return BatchDeleteResponse(
            ok=True,
            deleted_count=len(deleted),
            deleted_ids=deleted,
            backup_commit=backup_hash,
        )

    @api.post("/notebooks/{notebook_id}/structured-doc", response_model=GenerateStructuredDocResponse)
    def generate_structured_doc_endpoint(
        notebook_id: str,
        body: GenerateStructuredDocRequest,
    ) -> GenerateStructuredDocResponse:
        with vault_lock:
            vault = _open_vault()
            try:
                try:
                    res = generate_structured_document(
                        notebook_id=notebook_id,
                        page_id=body.page_id,
                        page_images_base64=body.page_images_base64,
                        language=body.language,
                        mode=body.mode,
                        router=router_llm,
                        vault=vault,
                    )
                except LookupError as exc:
                    raise HTTPException(status_code=404, detail=str(exc)) from exc
            finally:
                vault.close()
        return res

    @api.post("/flashcards/generate-now", response_model=GenerateFlashcardsNowResponse)
    def generate_flashcards_now_endpoint(
        body: GenerateFlashcardsNowRequest,
    ) -> GenerateFlashcardsNowResponse:
        vault = _open_vault()
        try:
            res = generate_flashcards_now(
                folder_ids=body.folder_ids,
                notebook_ids=body.notebook_ids,
                page_id=body.page_id,
                max_cards_per_notebook=body.max_cards_per_notebook,
                language=body.language,
                router=router_llm,
                vault=vault,
                db_lock=vault_lock,
            )
            if res.created_cards > 0:
                with vault_lock:
                    tm = VaultTimeMachine(cfg.paths.vault_dir)
                    tm.ensure_initialized()
                    tm.snapshot(
                        f"feat(flashcards): on-demand generated {res.created_cards} card(s)"
                    )
            return res
        finally:
            vault.close()

    @api.delete("/notebooks/{notebook_id}")
    def delete_notebook(notebook_id: str) -> dict[str, Any]:
        with vault_lock:
            vault = _open_vault()
            try:
                doc = vault.get_studio_notebook(notebook_id)
                if doc is None:
                    raise HTTPException(status_code=404, detail="Notebook not found")
                # Pre-delete Git Time Machine safety snapshot
                tm = VaultTimeMachine(cfg.paths.vault_dir)
                tm.ensure_initialized()
                backup = tm.snapshot(f"backup(delete): before deleting '{doc['title']}'")
                nb_dir = notebook_vault_dir(cfg.paths.vault_dir, doc["subject_area"], doc["title"])
                vault.delete_studio_notebook(notebook_id)
                if nb_dir.exists() and nb_dir.resolve().is_relative_to(cfg.paths.vault_dir.resolve()):
                    shutil.rmtree(nb_dir)
                tm.snapshot(f"chore(delete): removed notebook '{doc['title']}'")
            finally:
                vault.close()
        return {
            "ok": True,
            "deleted_notebook_id": notebook_id,
            "backup_commit": backup.commit_hash if backup else None,
        }

    @api.post("/notebooks/{notebook_id}/ops", response_model=PushNotebookOpsResponse)
    def push_notebook_ops(notebook_id: str, body: PushNotebookOpsRequest) -> PushNotebookOpsResponse:
        ops_dicts = [op.model_dump() for op in body.ops]
        has_destructive = any(op.op_type == "page_delete" for op in body.ops)
        materialized_pdf: str | None = None
        snapshot_commit: str | None = None

        with vault_lock:
            vault = _open_vault()
            try:
                tm = VaultTimeMachine(cfg.paths.vault_dir)
                if has_destructive:
                    tm.ensure_initialized()
                    tm.snapshot(f"backup(page-delete): pre-delete snapshot for {notebook_id[:8]}")

                try:
                    res = vault.apply_notebook_ops(notebook_id, ops_dicts)
                except LookupError as exc:
                    raise HTTPException(status_code=404, detail=str(exc)) from exc

                if body.auto_materialize and res["applied_count"] > 0:
                    mat = materialize_notebook(vault, notebook_id, generate_pdf=True)
                    materialized_pdf = mat.get("pdf")

                if res["applied_count"] > 0:
                    indexable_page_ids: set[str] = set()
                    for op in body.ops:
                        if op.op_type == "upsert_object" and op.page_id:
                            obj = op.payload.get("object")
                            if isinstance(obj, dict) and obj.get("object_type") in (
                                "text",
                                "latex",
                                "socratic_note",
                            ):
                                indexable_page_ids.add(op.page_id)
                        elif (op.op_type == "delete_object" and op.page_id) or (
                            op.op_type == "page_meta"
                            and op.page_id
                            and "ocr_markdown" in op.payload
                        ):
                            indexable_page_ids.add(op.page_id)
                        elif op.op_type == "page_insert":
                            pid = str(op.payload.get("page_id") or op.page_id or "")
                            has_text = bool(str(op.payload.get("ocr_markdown") or "").strip()) or any(
                                isinstance(ob, dict)
                                and ob.get("object_type") in ("text", "latex", "socratic_note")
                                for ob in (op.payload.get("objects") or [])
                            )
                            if pid and has_text:
                                indexable_page_ids.add(pid)
                    for pid in indexable_page_ids:
                        with contextlib.suppress(Exception):
                            index_notebook_page_from_vault(vault, pid, router=router_llm)

                if body.create_snapshot or has_destructive:
                    tm.ensure_initialized()
                    commit = tm.snapshot(
                        body.snapshot_message
                        or f"sync(notebook): {res['applied_count']} op(s) on {notebook_id[:8]}"
                    )
                    snapshot_commit = commit.commit_hash if commit else None
            finally:
                vault.close()

        return PushNotebookOpsResponse(
            ok=True,
            notebook_id=notebook_id,
            applied_count=res["applied_count"],
            skipped_duplicates=res["skipped_duplicates"],
            latest_op_seq=res["latest_op_seq"],
            materialized_pdf=materialized_pdf,
            snapshot_commit=snapshot_commit,
        )

    @api.get("/notebooks/{notebook_id}/ops", response_model=PullNotebookOpsResponse)
    def pull_notebook_ops(
        notebook_id: str,
        since_seq: int = Query(default=0, ge=0),
    ) -> PullNotebookOpsResponse:
        with vault_lock:
            vault = _open_vault()
            try:
                doc = vault.get_studio_notebook(notebook_id)
                if doc is None:
                    raise HTTPException(status_code=404, detail="Notebook not found")
                ops = vault.pull_notebook_ops(notebook_id, since_seq=since_seq)
                latest = int(doc.get("latest_op_seq", 0))
            finally:
                vault.close()
        return PullNotebookOpsResponse(notebook_id=notebook_id, latest_op_seq=latest, ops=ops)

    @api.post("/notebooks/import-cnote", response_model=NotebookDocumentDto)
    def import_cnote_endpoint(body: ImportCnoteRequest) -> NotebookDocumentDto:
        if not body.cnote_path and not body.cnote_base64:
            raise HTTPException(status_code=400, detail="Provide cnote_path or cnote_base64")

        with vault_lock:
            vault = _open_vault()
            try:
                if body.cnote_path:
                    res = import_cnote_to_studio(
                        Path(body.cnote_path).expanduser(),
                        vault,
                        title=body.title,
                        subject_area=body.subject_area,
                        language=body.language,
                    )
                else:
                    assert body.cnote_base64 is not None
                    raw_bytes = base64.b64decode(body.cnote_base64)
                    with tempfile.TemporaryDirectory() as td:
                        tmp_cnote = Path(td) / safe_fs_name(body.filename, "imported.cnote")
                        if not tmp_cnote.name.endswith(".cnote"):
                            tmp_cnote = tmp_cnote.with_suffix(".cnote")
                        tmp_cnote.write_bytes(raw_bytes)
                        res = import_cnote_to_studio(
                            tmp_cnote,
                            vault,
                            title=body.title,
                            subject_area=body.subject_area,
                            language=body.language,
                        )
            except FileNotFoundError as exc:
                raise HTTPException(status_code=400, detail=str(exc)) from exc
            finally:
                vault.close()

        return NotebookDocumentDto(**res["notebook"])

    @api.post("/notebooks/import-pdf", response_model=NotebookDocumentDto)
    def import_pdf_endpoint(body: ImportPdfRequest) -> NotebookDocumentDto:
        if not body.pdf_path and not body.pdf_base64:
            raise HTTPException(status_code=400, detail="Provide pdf_path or pdf_base64")

        with vault_lock:
            vault = _open_vault()
            try:
                if body.pdf_path:
                    res = import_pdf_to_studio(
                        Path(body.pdf_path).expanduser(),
                        vault,
                        title=body.title,
                        subject_area=body.subject_area,
                        language=body.language,
                        target_notebook_id=body.target_notebook_id,
                        insert_after_page_index=body.insert_after_page_index,
                        router=router_llm,
                    )
                else:
                    assert body.pdf_base64 is not None
                    raw_bytes = base64.b64decode(body.pdf_base64)
                    with tempfile.TemporaryDirectory() as td:
                        tmp_pdf = Path(td) / safe_fs_name(body.filename, "document.pdf")
                        if not tmp_pdf.name.endswith(".pdf"):
                            tmp_pdf = tmp_pdf.with_suffix(".pdf")
                        tmp_pdf.write_bytes(raw_bytes)
                        res = import_pdf_to_studio(
                            tmp_pdf,
                            vault,
                            title=body.title,
                            subject_area=body.subject_area,
                            language=body.language,
                            target_notebook_id=body.target_notebook_id,
                            insert_after_page_index=body.insert_after_page_index,
                            router=router_llm,
                        )
            except (FileNotFoundError, LookupError) as exc:
                raise HTTPException(status_code=404, detail=str(exc)) from exc
            finally:
                vault.close()

        return NotebookDocumentDto(**res["notebook"])

    def _render_pdf_background_for_page(page: dict[str, Any], dpi: int) -> Response:
        pdf_rel = page.get("pdf_asset_path")
        pdf_idx = page.get("pdf_page_index")
        if not pdf_rel or pdf_idx is None:
            raise HTTPException(status_code=404, detail="Page has no PDF background")

        pdf_file = (cfg.paths.vault_dir / str(pdf_rel)).resolve()
        if not pdf_file.is_relative_to(cfg.paths.vault_dir.resolve()) or not pdf_file.is_file():
            raise HTTPException(status_code=404, detail="PDF background file missing")

        import pymupdf as fitz

        with fitz.open(pdf_file) as pdf_doc:
            idx_int = int(pdf_idx)
            if idx_int < 0 or idx_int >= pdf_doc.page_count:
                raise HTTPException(status_code=404, detail="PDF page index out of bounds")
            pix = pdf_doc[idx_int].get_pixmap(dpi=dpi, alpha=False)
            png_bytes = pix.tobytes("png")
        return Response(content=png_bytes, media_type="image/png")

    @api.get("/notebooks/{notebook_id}/pdf-page/{page_index}")
    def render_notebook_pdf_background(
        notebook_id: str,
        page_index: int,
        dpi: int = Query(default=180, ge=72, le=300),
    ) -> Response:
        with vault_lock:
            vault = _open_vault()
            try:
                doc = vault.get_studio_notebook(notebook_id)
            finally:
                vault.close()
        if doc is None:
            raise HTTPException(status_code=404, detail="Notebook not found")
        matching = [p for p in doc["pages"] if int(p["page_index"]) == page_index]
        if not matching:
            raise HTTPException(status_code=404, detail="Page not found")
        return _render_pdf_background_for_page(matching[0], dpi=dpi)

    @api.get("/notebooks/{notebook_id}/pages/{page_id}/pdf-background")
    def render_notebook_pdf_background_by_page_id(
        notebook_id: str,
        page_id: str,
        dpi: int = Query(default=180, ge=72, le=300),
    ) -> Response:
        with vault_lock:
            vault = _open_vault()
            try:
                doc = vault.get_studio_notebook(notebook_id)
            finally:
                vault.close()
        if doc is None:
            raise HTTPException(status_code=404, detail="Notebook not found")
        matching = [p for p in doc["pages"] if str(p["id"]) == page_id]
        if not matching:
            raise HTTPException(status_code=404, detail="Page not found")
        return _render_pdf_background_for_page(matching[0], dpi=dpi)

    @api.get("/notebooks/{notebook_id}/export.pdf")
    def export_notebook_pdf(notebook_id: str) -> FileResponse:
        with vault_lock:
            vault = _open_vault()
            try:
                mat = materialize_notebook(vault, notebook_id, generate_pdf=True)
            except LookupError as exc:
                raise HTTPException(status_code=404, detail=str(exc)) from exc
            finally:
                vault.close()
        pdf_path = Path(mat["pdf"])
        return FileResponse(pdf_path, media_type="application/pdf", filename=pdf_path.name)

    @api.get("/notebooks/{notebook_id}/assets/graphics/{filename}")
    def get_notebook_graphic(notebook_id: str, filename: str) -> FileResponse:
        with vault_lock:
            vault = _open_vault()
            try:
                doc = vault.get_studio_notebook(notebook_id)
            finally:
                vault.close()
        if doc is None:
            raise HTTPException(status_code=404, detail="Notebook not found")
        nb_dir = notebook_vault_dir(cfg.paths.vault_dir, doc["subject_area"], doc["title"])
        base = (nb_dir / "assets" / "graphics").resolve()
        candidate = (base / filename).resolve()
        if not candidate.is_relative_to(base) or not candidate.is_file():
            raise HTTPException(status_code=404, detail="Notebook graphic not found")
        media = "image/svg+xml" if candidate.suffix.lower() == ".svg" else "image/png"
        return FileResponse(candidate, media_type=media)

    @api.post("/notebooks/{notebook_id}/audio/{page_id}")
    async def upload_page_audio(
        notebook_id: str,
        page_id: str,
        request: Request,
        duration_ms: int = Query(default=0, ge=0),
    ) -> dict[str, Any]:
        audio_bytes = await request.body()
        if not audio_bytes:
            raise HTTPException(status_code=400, detail="Empty audio body")
        ctype = request.headers.get("content-type", "audio/webm").lower()
        ext = ".m4a" if ("mp4" in ctype or "m4a" in ctype) else (".wav" if "wav" in ctype else ".webm")

        with vault_lock:
            vault = _open_vault()
            try:
                doc = vault.get_studio_notebook(notebook_id)
                if doc is None:
                    raise HTTPException(status_code=404, detail="Notebook not found")
                nb_dir = notebook_vault_dir(cfg.paths.vault_dir, doc["subject_area"], doc["title"])
                audio_dir = nb_dir / "assets" / "audio"
                audio_dir.mkdir(parents=True, exist_ok=True)
                out_file = audio_dir / f"{safe_fs_name(page_id, 'page')}{ext}"
                out_file.write_bytes(audio_bytes)
                rel = str(out_file.relative_to(cfg.paths.vault_dir))
                vault.apply_notebook_ops(
                    notebook_id,
                    [
                        {
                            "client_op_id": f"audio_{page_id}_{duration_ms}_{len(audio_bytes)}",
                            "page_id": page_id,
                            "op_type": "audio_attach",
                            "payload": {"audio_asset_path": rel, "audio_duration_ms": duration_ms},
                        }
                    ],
                )
            finally:
                vault.close()
        return {"ok": True, "audio_asset_path": rel, "audio_duration_ms": duration_ms}

    @api.get("/notebooks/{notebook_id}/audio/{page_id}")
    def download_page_audio(notebook_id: str, page_id: str) -> FileResponse:
        with vault_lock:
            vault = _open_vault()
            try:
                doc = vault.get_studio_notebook(notebook_id)
            finally:
                vault.close()
        if doc is None:
            raise HTTPException(status_code=404, detail="Notebook not found")
        matching = [p for p in doc["pages"] if str(p["id"]) == page_id]
        if not matching or not matching[0].get("audio_asset_path"):
            raise HTTPException(status_code=404, detail="Page audio not found")
        audio_path = (cfg.paths.vault_dir / str(matching[0]["audio_asset_path"])).resolve()
        if not audio_path.is_relative_to(cfg.paths.vault_dir.resolve()) or not audio_path.is_file():
            raise HTTPException(status_code=404, detail="Audio file missing")
        media = "audio/mp4" if audio_path.suffix == ".m4a" else ("audio/wav" if audio_path.suffix == ".wav" else "audio/webm")
        return FileResponse(audio_path, media_type=media)

    @api.get("/notebooks/{notebook_id}/anchors", response_model=NotebookAnchorsResponse)
    def get_notebook_anchors(notebook_id: str) -> NotebookAnchorsResponse:
        with vault_lock:
            vault = _open_vault()
            try:
                anchors = vault.list_notebook_anchors(notebook_id)
            finally:
                vault.close()
        return NotebookAnchorsResponse(
            notebook_id=notebook_id,
            anchors=[PageAnchorMarkerDto(**a) for a in anchors],
        )

    # ---------------- Cognitive Lasso Endpoints ----------------

    @api.post("/lasso/audit-proof", response_model=LassoAuditResponse)
    def lasso_audit_endpoint(body: LassoAuditRequest) -> LassoAuditResponse:
        return lasso_audit_proof(
            image_base64=body.image_base64,
            router=router_llm,
            latex_hint=body.latex_hint,
            language=body.language,
        )

    @api.post("/lasso/embed-graphic", response_model=LassoGraphicResponse)
    def lasso_graphic_endpoint(body: LassoGraphicRequest) -> LassoGraphicResponse:
        with vault_lock:
            vault = _open_vault()
            try:
                return lasso_embed_graphic(
                    notebook_id=body.notebook_id,
                    page_id=body.page_id,
                    prompt_or_latex=body.prompt_or_latex,
                    engine=body.engine,
                    theme_mode=body.theme_mode,
                    language=body.language,
                    cfg=cfg,
                    router=router_llm,
                    vault=vault,
                )
            finally:
                vault.close()

    @api.post("/lasso/distill-cards", response_model=LassoDistillResponse)
    def lasso_distill_endpoint(body: LassoDistillRequest) -> LassoDistillResponse:
        with vault_lock:
            vault = _open_vault()
            try:
                res = lasso_distill_cards(
                    notebook_id=body.notebook_id,
                    page_id=body.page_id,
                    page_index=body.page_index,
                    anchor_bbox=body.anchor_bbox,
                    image_base64=body.image_base64,
                    latex_hint=body.latex_hint,
                    subject_area=body.subject_area,
                    language=body.language,
                    router=router_llm,
                    vault=vault,
                )
                tm = VaultTimeMachine(cfg.paths.vault_dir)
                tm.ensure_initialized()
                tm.snapshot(f"feat(lasso): distill '{res.concept_title}' ({len(res.card_ids)} card(s))")
                return res
            finally:
                vault.close()

    # ---------------- Semantic Search ----------------

    @api.get("/search/notebooks", response_model=NotebookSearchResponse)
    def search_notebooks_endpoint(
        request: Request,
        q: str = Query(min_length=1),
        limit: int = Query(default=15, ge=1, le=50),
        include_paths: bool = Query(default=False),
    ) -> NotebookSearchResponse:
        client_host = (request.client.host if request.client else "").strip()
        forwarded = request.headers.get("x-forwarded-for", "").strip()
        first_hop = forwarded.split(",", 1)[0].strip() if forwarded else ""
        is_loopback = client_host in ("127.0.0.1", "::1", "localhost", "testclient") and (
            not first_hop or first_hop in ("127.0.0.1", "::1", "localhost", "testclient")
        )
        with vault_lock:
            vault = _open_vault()
            try:
                hits = search_notebooks_semantic(q, vault=vault, router=router_llm, limit=limit)
            finally:
                vault.close()
        if include_paths and is_loopback:
            for hit in hits:
                nb_dir = notebook_vault_dir(cfg.paths.vault_dir, hit.subject_area, hit.notebook_title)
                stem = safe_fs_name(hit.notebook_title, "Notebook")
                pdf_p = nb_dir / f"{stem}.pdf"
                md_p = nb_dir / f"{stem}.md"
                tex_p = nb_dir / f"{stem}.tex"
                if pdf_p.is_file():
                    hit.pdf_path = str(pdf_p)
                if md_p.is_file():
                    hit.markdown_path = str(md_p)
                if tex_p.is_file():
                    hit.latex_path = str(tex_p)
        return NotebookSearchResponse(query=q, hits=hits)

    # ---------------- Git Time Machine & Finder Readings ----------------

    @api.get("/vault/history", response_model=VaultHistoryResponse)
    def vault_history(
        limit: int = Query(default=30, ge=1, le=100),
        notebook_id: str | None = Query(default=None),
    ) -> VaultHistoryResponse:
        path_filter: str | None = None
        if notebook_id:
            with vault_lock:
                vault = _open_vault()
                try:
                    doc = vault.get_studio_notebook(notebook_id)
                    if doc is not None:
                        nb_dir = notebook_vault_dir(cfg.paths.vault_dir, doc["subject_area"], doc["title"])
                        path_filter = str(nb_dir.relative_to(cfg.paths.vault_dir))
                finally:
                    vault.close()
        tm = VaultTimeMachine(cfg.paths.vault_dir)
        commits = tm.list_history(limit=limit, path_filter=path_filter)
        return VaultHistoryResponse(
            repo_initialized=tm.is_initialized,
            commits=[
                VaultCommitDto(
                    commit_hash=c.commit_hash,
                    short_hash=c.short_hash,
                    timestamp=c.timestamp,
                    message=c.message,
                    files_changed=c.files_changed,
                )
                for c in commits
            ],
        )

    @api.post("/vault/snapshot")
    def vault_snapshot(body: VaultSnapshotRequest) -> dict[str, Any]:
        with vault_lock:
            tm = VaultTimeMachine(cfg.paths.vault_dir)
            tm.ensure_initialized()
            commit = tm.snapshot(body.message)
        return {
            "ok": True,
            "commit_hash": commit.commit_hash if commit else None,
            "message": commit.message if commit else "No changes to commit",
        }

    @api.post("/vault/restore", response_model=VaultRestoreResponse)
    def vault_restore(body: VaultRestoreRequest) -> VaultRestoreResponse:
        with vault_lock:
            vault = _open_vault()
            try:
                doc = vault.get_studio_notebook(body.notebook_id)
                tm = VaultTimeMachine(cfg.paths.vault_dir)
                if doc is not None:
                    nb_dir = notebook_vault_dir(cfg.paths.vault_dir, doc["subject_area"], doc["title"])
                    rel_dir = str(nb_dir.relative_to(cfg.paths.vault_dir))
                else:
                    found_rel = tm.find_notebook_rel_dir_in_commit(body.commit_hash, body.notebook_id)
                    if not found_rel:
                        raise HTTPException(status_code=404, detail="Notebook not found in vault or commit")
                    rel_dir = found_rel
                try:
                    res = tm.restore_notebook_from_commit(
                        commit_hash=body.commit_hash,
                        notebook_rel_dir=rel_dir,
                        page_index=body.page_index,
                        auto_commit=False,
                    )
                except (FileNotFoundError, IndexError, RuntimeError, ValueError) as exc:
                    raise HTTPException(status_code=400, detail=str(exc)) from exc

                vault.restore_notebook_document(
                    res["document"],
                    page_index_only=body.page_index,
                )
                materialize_notebook(vault, body.notebook_id, generate_pdf=True)
                after = tm.snapshot(
                    f"restore(time-machine): {rel_dir}"
                    + (f" page {body.page_index}" if body.page_index is not None else "")
                    + f" from {body.commit_hash[:8]}"
                )
                restored_commit = after.commit_hash if after else str(res["restored_commit"])
            finally:
                vault.close()

        return VaultRestoreResponse(
            ok=True,
            backup_commit=res["backup_commit"],
            restored_commit=restored_commit,
            notebook_id=body.notebook_id,
            page_index=body.page_index,
            restored_files=list(res["restored_files"]),
        )

    @api.post("/vault/scan-readings")
    def vault_scan_readings() -> dict[str, Any]:
        with vault_lock:
            vault = _open_vault()
            try:
                return scan_and_ingest_readings_once(cfg, vault, router=router_llm)
            finally:
                vault.close()

    return api
