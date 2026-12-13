"""FastAPI + Pydantic v2 local mirror server with OpenAPI 3.1, GZip, safe CORS, and SPA serving."""

from __future__ import annotations

import base64
import mimetypes
import os
import tempfile
import threading
from pathlib import Path
from typing import Any

import structlog
import uvicorn
from fastapi import FastAPI, HTTPException, Query, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.middleware.gzip import GZipMiddleware
from fastapi.responses import FileResponse, JSONResponse, Response

from studio_worker.adapters.llm_router import LlmPort, ModelRouter
from studio_worker.adapters.vault_sqlite import VaultRepository
from studio_worker.config import AppConfig, load_app_config
from studio_worker.domain.contracts import (
    CardDto,
    CardsListResponse,
    EvaluateRequest,
    HealthResponse,
    HomeMetricsResponse,
    OverrideRatingRequest,
    OverrideRatingResponse,
    PencilToLatexRequest,
    PencilToLatexResponse,
)
from studio_worker.domain.notebook_models import BatchDeleteRequest, BatchDeleteResponse
from studio_worker.entrypoints.notebooks_router import build_notebooks_router
from studio_worker.services.evaluator import evaluate_answer, override_card_rating
from studio_worker.services.pencil import recognize_handwritten_math

logger = structlog.get_logger(__name__)

mimetypes.add_type("application/wasm", ".wasm")
mimetypes.add_type("application/javascript", ".js")
mimetypes.add_type("image/svg+xml", ".svg")

MAX_REQUEST_BODY_BYTES = 25 * 1024 * 1024


def _serialize_card(c: dict[str, Any]) -> CardDto:
    cid = str(c["id"])
    payload = dict(c)
    for key in ("front_svg", "back_svg", "front_png", "back_png"):
        p_val = c.get(f"{key}_path")
        payload[f"{key}_url"] = (
            f"/graphics/{cid}/{Path(str(p_val)).name}"
            if p_val and Path(str(p_val)).exists()
            else None
        )
    return CardDto(**payload)


def _allowed_origins_from_env() -> list[str]:
    raw = os.environ.get(
        "KANDLY_LOCAL_ALLOWED_ORIGINS",
        "http://127.0.0.1:8765,http://localhost:8765",
    )
    return [o.strip() for o in raw.split(",") if o.strip()]


def create_app(
    cfg: AppConfig | None = None,
    router: LlmPort | None = None,
) -> FastAPI:
    resolved_cfg = cfg or load_app_config()
    resolved_router: LlmPort = router or ModelRouter()
    vault_lock = threading.Lock()

    app = FastAPI(
        title="Kandly Local Studio API",
        version="0.2.0",
        description="Typed FastAPI mirror of Kandly LocalVault, FSRS v6, Socratic evaluator, and PWA static host.",
    )
    app.add_middleware(GZipMiddleware, minimum_size=512)
    app.add_middleware(
        CORSMiddleware,
        allow_origins=_allowed_origins_from_env(),
        allow_origin_regex=r"^https?://(127\.0\.0\.1|localhost)(:\d+)?$",
        allow_credentials=False,
        allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
        allow_headers=["authorization", "x-client-info", "apikey", "content-type"],
    )

    @app.middleware("http")
    async def enforce_body_limit(request: Request, call_next: Any) -> Response:
        cl_raw = request.headers.get("content-length")
        if cl_raw is not None:
            try:
                if int(cl_raw) > MAX_REQUEST_BODY_BYTES:
                    return JSONResponse({"error": "Request body exceeds 25 MB limit"}, status_code=413)
            except ValueError:
                return JSONResponse({"error": "Invalid Content-Length header"}, status_code=400)
        return await call_next(request)  # type: ignore[no-any-return]

    def _open_vault() -> VaultRepository:
        return VaultRepository(resolved_cfg.paths.vault_dir)

    @app.get("/health", response_model=HealthResponse)
    def health() -> HealthResponse:
        with vault_lock:
            vault = _open_vault()
            try:
                cards = vault.list_cards()
                due = vault.list_due_cards()
            finally:
                vault.close()
        return HealthResponse(ok=True, mode="local_vault", cards_count=len(cards), due_count=len(due))

    @app.get("/metrics/home", response_model=HomeMetricsResponse)
    def metrics_home() -> HomeMetricsResponse:
        with vault_lock:
            vault = _open_vault()
            try:
                metrics = vault.get_home_metrics()
            finally:
                vault.close()
        next_card = _serialize_card(metrics["next_due_card"]) if metrics.get("next_due_card") else None
        metrics["next_due_card"] = next_card
        return HomeMetricsResponse(**metrics)

    @app.get("/cards/due", response_model=CardsListResponse)
    def cards_due() -> CardsListResponse:
        with vault_lock:
            vault = _open_vault()
            try:
                due = vault.list_due_cards()
            finally:
                vault.close()
        return CardsListResponse(cards=[_serialize_card(c) for c in due])

    @app.get("/cards", response_model=CardsListResponse)
    def list_cards(
        status: str | None = Query(default=None),
        subject: str | None = Query(default=None),
    ) -> CardsListResponse:
        with vault_lock:
            vault = _open_vault()
            try:
                cards = vault.list_cards(status=status, subject_area=subject)
            finally:
                vault.close()
        return CardsListResponse(cards=[_serialize_card(c) for c in cards])

    @app.post("/cards/batch-delete", response_model=BatchDeleteResponse)
    def batch_delete_cards(body: BatchDeleteRequest) -> BatchDeleteResponse:
        with vault_lock:
            vault = _open_vault()
            try:
                deleted = vault.delete_cards(body.ids)
            finally:
                vault.close()
        return BatchDeleteResponse(
            ok=True,
            deleted_count=len(deleted),
            deleted_ids=deleted,
        )

    @app.get("/graphics/{card_id}/{filename}")
    def get_graphic(card_id: str, filename: str) -> FileResponse:
        base_dir = (resolved_cfg.paths.vault_dir / "graphics" / "cards").resolve()
        candidate = (base_dir / card_id / filename).resolve()
        if not candidate.is_relative_to(base_dir) or candidate.parent.parent != base_dir:
            raise HTTPException(status_code=403, detail="Forbidden graphic path")
        if not candidate.is_file():
            raise HTTPException(status_code=404, detail="Graphic not found")
        media_type = "image/svg+xml" if candidate.suffix.lower() == ".svg" else "image/png"
        return FileResponse(candidate, media_type=media_type)

    @app.post("/functions/v1/pencil-to-latex", response_model=PencilToLatexResponse)
    def pencil_to_latex(body: PencilToLatexRequest) -> PencilToLatexResponse:
        try:
            img_bytes = base64.b64decode(body.image_base64)
        except Exception as exc:
            raise HTTPException(status_code=400, detail=f"Invalid base64 image: {exc}") from exc
        res = recognize_handwritten_math(
            img_bytes,
            resolved_router,
            context_hint=body.context_hint,
        )
        return PencilToLatexResponse(**res)

    @app.post("/functions/v1/evaluate-answer")
    def evaluate_endpoint(body: EvaluateRequest) -> JSONResponse:
        if body.action == "override_rating":
            assert body.override_rating is not None
            with vault_lock:
                vault = _open_vault()
                try:
                    res = override_card_rating(
                        vault=vault,
                        card_prefix=body.card_id,
                        rating=body.override_rating,
                        review_log_id=body.review_log_id,
                        desired_retention=resolved_cfg.study.target_retention,
                    )
                except LookupError as exc:
                    raise HTTPException(status_code=404, detail=str(exc)) from exc
                finally:
                    vault.close()
            return JSONResponse(res)

        assert body.confidence_level is not None
        with vault_lock:
            vault = _open_vault()
            try:
                card = vault.get_card_by_prefix(body.card_id)
                if card is None:
                    raise HTTPException(status_code=404, detail="Card not found")
                if body.audio_base64:
                    mime = body.audio_mime_type.lower()
                    suffix = (
                        ".webm"
                        if "webm" in mime
                        else (".m4a" if ("mp4" in mime or "m4a" in mime) else (".ogg" if "ogg" in mime else ".wav"))
                    )
                    with tempfile.NamedTemporaryFile(suffix=suffix, delete=True) as tmp:
                        tmp.write(base64.b64decode(body.audio_base64))
                        tmp.flush()
                        res = evaluate_answer(
                            card=card,
                            confidence_level=body.confidence_level,
                            attempt_count=body.attempt_count,
                            router=resolved_router,
                            vault=vault,
                            student_text=body.student_text,
                            scratchpad_latex=body.scratchpad_latex,
                            audio_path=Path(tmp.name),
                            prior_socratic_question=body.prior_socratic_question,
                            desired_retention=resolved_cfg.study.target_retention,
                            override_rating=body.override_rating,
                        )
                else:
                    res = evaluate_answer(
                        card=card,
                        confidence_level=body.confidence_level,
                        attempt_count=body.attempt_count,
                        router=resolved_router,
                        vault=vault,
                        student_text=body.student_text,
                        scratchpad_latex=body.scratchpad_latex,
                        prior_socratic_question=body.prior_socratic_question,
                        desired_retention=resolved_cfg.study.target_retention,
                        override_rating=body.override_rating,
                    )
            finally:
                vault.close()
        return JSONResponse(res)

    @app.post("/cards/{card_id}/override-rating", response_model=OverrideRatingResponse)
    @app.post("/cards/{card_id}/rate", response_model=OverrideRatingResponse)
    def override_rating_endpoint(card_id: str, body: OverrideRatingRequest) -> OverrideRatingResponse:
        with vault_lock:
            vault = _open_vault()
            try:
                res = override_card_rating(
                    vault=vault,
                    card_prefix=card_id,
                    rating=body.rating,
                    review_log_id=body.review_log_id,
                    desired_retention=resolved_cfg.study.target_retention,
                )
            except LookupError as exc:
                raise HTTPException(status_code=404, detail=str(exc)) from exc
            finally:
                vault.close()
        return OverrideRatingResponse(**res)

    app.include_router(
        build_notebooks_router(
            cfg=resolved_cfg,
            router_llm=resolved_router,
            vault_lock=vault_lock,
        )
    )

    @app.get("/{full_path:path}", include_in_schema=False)
    def serve_web_spa(full_path: str) -> Response:
        web_root = (resolved_cfg.repo_root / "study_app" / "build" / "web").resolve()
        if not web_root.exists():
            return JSONResponse({"error": "Not found"}, status_code=404)
        rel = full_path.lstrip("/") or "index.html"
        candidate = (web_root / rel).resolve()
        if not candidate.is_relative_to(web_root) or not candidate.is_file():
            candidate = (web_root / "index.html").resolve()
        if not candidate.is_file():
            return JSONResponse({"error": "Not found"}, status_code=404)
        if candidate.suffix.lower() == ".wasm":
            media_type = "application/wasm"
        elif candidate.suffix.lower() == ".js":
            media_type = "application/javascript"
        else:
            guessed, _ = mimetypes.guess_type(str(candidate))
            media_type = guessed or "application/octet-stream"
        return FileResponse(candidate, media_type=media_type)

    return app


def export_openapi_schema(output_path: Path, cfg: AppConfig | None = None) -> Path:
    import json

    app = create_app(cfg=cfg)
    schema = app.openapi()
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(json.dumps(schema, indent=2) + "\n", encoding="utf-8")
    return output_path


def run_local_server(host: str = "127.0.0.1", port: int = 8765) -> None:
    cfg = load_app_config()
    app = create_app(cfg=cfg)
    logger.info("kandly_local_api_starting", host=host, port=port)
    uvicorn.run(app, host=host, port=port, log_level="info")
