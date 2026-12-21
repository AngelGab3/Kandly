"""FastAPI + Pydantic v2 local mirror server with OpenAPI 3.1, GZip, safe CORS, and SPA serving."""

from __future__ import annotations

import base64
import html
import mimetypes
import os
import tempfile
import threading
import time
from datetime import UTC, datetime
from pathlib import Path
from typing import Any

import structlog
import uvicorn
from fastapi import FastAPI, HTTPException, Query, Request, WebSocket, WebSocketDisconnect
from fastapi.middleware.cors import CORSMiddleware
from fastapi.middleware.gzip import GZipMiddleware
from fastapi.responses import FileResponse, HTMLResponse, JSONResponse, Response

from studio_worker.adapters.llm_router import LlmPort, ModelRouter
from studio_worker.adapters.local_models import (
    DEFAULT_WHISPER_MODEL,
    get_local_registry,
    get_process_rss_mb,
)
from studio_worker.adapters.obsidian_pdf_materializer import notebook_vault_dir, safe_fs_name
from studio_worker.adapters.terminal_qr import (
    build_kandly_connect_uri,
    get_lan_ipv4,
    render_qr_svg,
)
from studio_worker.adapters.vault_sqlite import VaultRepository
from studio_worker.config import AppConfig, load_app_config
from studio_worker.domain.contracts import (
    CardDto,
    CardsListResponse,
    DesktopBonjourInfo,
    DesktopBridgeInfo,
    DesktopFlashcardsTodayResponse,
    DesktopFsrsInfo,
    DesktopIpadInfo,
    DesktopLocalModelsInfo,
    DesktopLocalModelSlot,
    DesktopNotebookPaths,
    DesktopRecentNotebook,
    DesktopSummaryResponse,
    DesktopWorkerInfo,
    EvaluateRequest,
    HealthResponse,
    HomeMetricsResponse,
    LocalTranscribeRequest,
    LocalTranscribeResponse,
    OverrideRatingRequest,
    OverrideRatingResponse,
    PencilToLatexRequest,
    PencilToLatexResponse,
    SyncCardsBatchRequest,
    SyncCardsBatchResponse,
    UnloadModelsRequest,
    UnloadModelsResponse,
)
from studio_worker.domain.notebook_models import BatchDeleteRequest, BatchDeleteResponse
from studio_worker.entrypoints.notebooks_router import build_notebooks_router
from studio_worker.services.evaluator import evaluate_answer, override_card_rating
from studio_worker.services.pencil import recognize_handwritten_math
from studio_worker.services.pencil_bridge import (
    BridgeCancelCapture,
    BridgeCaptureResult,
    BridgeRequestCapture,
    BridgeSubmitCapture,
    PencilBridgeHub,
    get_or_create_bridge_token,
    verify_bridge_token,
)

logger = structlog.get_logger(__name__)

mimetypes.add_type("application/wasm", ".wasm")
mimetypes.add_type("application/javascript", ".js")
mimetypes.add_type("image/svg+xml", ".svg")

MAX_REQUEST_BODY_BYTES = 25 * 1024 * 1024
_LOOPBACK_HOSTS = frozenset({"127.0.0.1", "::1", "localhost", "testclient"})


class DesktopRuntimeState:
    """Thread-safe runtime telemetry for the local desktop widget and API."""

    def __init__(
        self,
        *,
        host: str = "127.0.0.1",
        port: int = 8765,
        bonjour_active: bool = False,
        bonjour_service_name: str | None = None,
    ) -> None:
        self._lock = threading.Lock()
        self.started_at_monotonic = time.monotonic()
        self.host = host
        self.port = port
        self.bonjour_active = bonjour_active
        self.bonjour_service_name = bonjour_service_name
        self._last_lan_client_ip: str | None = None
        self._last_lan_seen_at: str | None = None
        self._last_lan_seen_monotonic: float | None = None

    def record_client_ip(self, client_ip: str) -> None:
        clean = (client_ip or "").strip()
        if not clean or clean in _LOOPBACK_HOSTS:
            return
        with self._lock:
            self._last_lan_client_ip = clean
            self._last_lan_seen_at = datetime.now(UTC).isoformat()
            self._last_lan_seen_monotonic = time.monotonic()

    def snapshot_ipad(self, *, bridge_clients: int = 0) -> DesktopIpadInfo:
        now = time.monotonic()
        with self._lock:
            ip = self._last_lan_client_ip
            seen_at = self._last_lan_seen_at
            seen_mono = self._last_lan_seen_monotonic
        seconds_since = round(max(0.0, now - seen_mono), 1) if seen_mono is not None else None
        bridge_connected = bridge_clients > 0
        connected_recently = bridge_connected or (seconds_since is not None and seconds_since <= 300.0)
        return DesktopIpadInfo(
            connected_recently=connected_recently,
            bridge_connected=bridge_connected,
            last_seen_at=seen_at,
            last_client_ip=ip,
            seconds_since_last_seen=seconds_since,
        )


def is_loopback_request(request: Request) -> bool:
    """Return True only when the direct peer and any forwarded header are loopback."""
    client_host = (request.client.host if request.client else "").strip()
    if client_host not in _LOOPBACK_HOSTS:
        return False
    forwarded = request.headers.get("x-forwarded-for", "").strip()
    if forwarded:
        first_hop = forwarded.split(",", 1)[0].strip()
        if first_hop and first_hop not in _LOOPBACK_HOSTS:
            return False
    return True


def _require_loopback(request: Request) -> None:
    if not is_loopback_request(request):
        raise HTTPException(status_code=403, detail="Endpoint restricted to localhost")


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
    runtime_state: DesktopRuntimeState | None = None,
) -> FastAPI:
    resolved_cfg = cfg or load_app_config()
    resolved_router: LlmPort = router or ModelRouter()
    runtime = runtime_state or DesktopRuntimeState()
    bridge_token = get_or_create_bridge_token()
    bridge_hub = PencilBridgeHub(router=resolved_router, token=bridge_token)
    vault_lock = threading.Lock()

    app = FastAPI(
        title="Kandly Local Studio API",
        version="0.2.0",
        description="Typed FastAPI mirror of Kandly LocalVault, FSRS v6, Socratic evaluator, and PWA static host.",
    )
    app.state.desktop_runtime = runtime
    app.state.pencil_bridge = bridge_hub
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
        if request.client and request.client.host:
            runtime.record_client_ip(request.client.host)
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

    @app.get("/api/desktop/summary", response_model=DesktopSummaryResponse)
    def desktop_summary(
        request: Request,
        recent_limit: int = Query(default=5, ge=1, le=20),
    ) -> DesktopSummaryResponse:
        _require_loopback(request)
        with vault_lock:
            vault = _open_vault()
            try:
                metrics = vault.get_home_metrics()
                all_notebooks = vault.list_studio_notebooks()[:recent_limit]
            finally:
                vault.close()

        recent_items: list[DesktopRecentNotebook] = []
        vault_dir = resolved_cfg.paths.vault_dir
        for nb in all_notebooks:
            nb_dir = notebook_vault_dir(vault_dir, nb["subject_area"], nb["title"])
            stem = safe_fs_name(nb["title"], "Notebook")
            pdf_p = nb_dir / f"{stem}.pdf"
            md_p = nb_dir / f"{stem}.md"
            tex_p = nb_dir / f"{stem}.tex"
            recent_items.append(
                DesktopRecentNotebook(
                    id=str(nb["id"]),
                    title=str(nb["title"]),
                    subject_area=str(nb["subject_area"]),
                    page_count=int(nb.get("page_count") or 0),
                    updated_at=str(nb.get("updated_at") or ""),
                    materialized=pdf_p.is_file() or md_p.is_file(),
                    paths=DesktopNotebookPaths(
                        dir=str(nb_dir),
                        pdf=str(pdf_p) if pdf_p.is_file() else None,
                        markdown=str(md_p) if md_p.is_file() else None,
                        latex=str(tex_p) if tex_p.is_file() else None,
                    ),
                )
            )

        reg_status = get_local_registry().status()
        rss_mb = float(reg_status.get("rss_mb", get_process_rss_mb()))
        lan_ip = get_lan_ipv4(None if runtime.host in ("0.0.0.0", "127.0.0.1", "::") else runtime.host)
        next_due = metrics.get("next_due_card")
        bridge_hub = getattr(app.state, "pencil_bridge", None)
        bridge_raw = bridge_hub.status() if bridge_hub is not None else {"ipad_clients": 0, "pending_captures": 0}
        bridge_info = DesktopBridgeInfo(**bridge_raw)

        return DesktopSummaryResponse(
            worker=DesktopWorkerInfo(
                ok=True,
                pid=os.getpid(),
                host=runtime.host,
                port=runtime.port,
                lan_ip=lan_ip,
                lan_url=f"http://{lan_ip}:{runtime.port}",
                rss_mb=rss_mb,
                uptime_seconds=round(max(0.0, time.monotonic() - runtime.started_at_monotonic), 1),
            ),
            bonjour=DesktopBonjourInfo(
                active=runtime.bonjour_active,
                service_type="_kandly._tcp",
                service_name=runtime.bonjour_service_name,
            ),
            ipad=runtime.snapshot_ipad(bridge_clients=bridge_info.ipad_clients),
            bridge=bridge_info,
            fsrs=DesktopFsrsInfo(
                due_today=int(metrics.get("due_count") or 0),
                active_total=int(metrics.get("active_total") or 0),
                backlog_count=int(metrics.get("backlog_count") or 0),
                released_today_count=int(metrics.get("released_today_count") or 0),
                streak_days=int(metrics.get("streak_days") or 0),
                pending_hypercorrections=int(metrics.get("pending_hypercorrections") or 0),
                next_due_title=str(next_due["title"]) if next_due else None,
                next_due_subject=str(next_due["subject_area"]) if (next_due and next_due.get("subject_area")) else None,
            ),
            recent_notebooks=recent_items,
            local_models=DesktopLocalModelsInfo(
                ttl_seconds=float(reg_status["ttl_seconds"]),
                rss_mb=rss_mb,
                loaded_slots=list(reg_status.get("loaded_slots") or []),
                in_flight_slots=list(reg_status.get("in_flight_slots") or []),
                embeddings=DesktopLocalModelSlot(**{
                    k: reg_status["embeddings"][k]
                    for k in ("loaded", "model_id", "idle_seconds", "in_flight")
                }),
                math_ocr=DesktopLocalModelSlot(**{
                    k: reg_status["math_ocr"][k]
                    for k in ("loaded", "model_id", "idle_seconds", "in_flight")
                }),
                whisper=DesktopLocalModelSlot(**{
                    k: reg_status["whisper"][k]
                    for k in ("loaded", "model_id", "idle_seconds", "in_flight")
                }),
            ),
        )

    @app.get("/api/desktop/qr", include_in_schema=False)
    def desktop_qr_page(request: Request) -> HTMLResponse:
        _require_loopback(request)
        lan_ip = get_lan_ipv4(
            None if runtime.host in ("0.0.0.0", "127.0.0.1", "::") else runtime.host
        )
        token = get_or_create_bridge_token()
        connect_uri = build_kandly_connect_uri(lan_ip, runtime.port, token=token)
        lan_url = f"http://{lan_ip}:{runtime.port}"
        web_url = f"http://127.0.0.1:{runtime.port}/"
        qr_svg = render_qr_svg(connect_uri, quiet_zone=4, module_size=8)
        bonjour_text = "_kandly._tcp activo" if runtime.bonjour_active else "Solo red local"

        safe_lan_url = html.escape(lan_url)
        safe_web_url = html.escape(web_url)
        safe_bonjour = html.escape(bonjour_text)
        safe_uri = html.escape(connect_uri)

        page = f"""<!doctype html>
<html lang="es">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Conectar iPad a Kandly</title>
  <style>
    :root {{
      color-scheme: light;
    }}
    * {{ box-sizing: border-box; }}
    body {{
      margin: 0;
      min-height: 100vh;
      display: grid;
      place-items: center;
      padding: 24px;
      background: #f8f2ea;
      color: #2c2420;
      font-family: -apple-system, BlinkMacSystemFont, "Plus Jakarta Sans", "SF Pro Text", system-ui, sans-serif;
      -webkit-font-smoothing: antialiased;
    }}
    .card {{
      width: 100%;
      max-width: 400px;
      background: #fffcf7;
      border: 1px solid rgba(44, 36, 32, 0.1);
      border-radius: 24px;
      padding: 28px 26px 24px;
      box-shadow: 0 18px 46px rgba(84, 58, 41, 0.1);
      text-align: center;
    }}
    h1 {{
      margin: 0 0 8px;
      font-size: 22px;
      font-weight: 700;
      letter-spacing: -0.02em;
    }}
    p.subtitle {{
      margin: 0 0 20px;
      font-size: 13.5px;
      line-height: 1.5;
      color: #6b5b52;
    }}
    .qr-box {{
      display: inline-flex;
      padding: 12px;
      background: #ffffff;
      border: 1px solid rgba(44, 36, 32, 0.08);
      border-radius: 18px;
      box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.9);
      margin-bottom: 18px;
    }}
    .qr-box svg {{
      display: block;
      width: 248px;
      height: 248px;
      max-width: 100%;
    }}
    .meta {{
      text-align: left;
      background: #f4ebe0;
      border-radius: 14px;
      padding: 12px 14px;
      margin-bottom: 18px;
      display: grid;
      gap: 8px;
      font-size: 12.5px;
    }}
    .meta-row {{
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 10px;
    }}
    .meta-label {{
      color: #77655b;
      flex-shrink: 0;
    }}
    .meta-val {{
      font-family: "JetBrains Mono", ui-monospace, SFMono-Regular, Menlo, monospace;
      font-size: 12px;
      color: #2c2420;
      word-break: break-all;
      text-align: right;
    }}
    .btn-row {{
      display: flex;
      gap: 8px;
      justify-content: center;
      flex-wrap: wrap;
    }}
    .btn-primary, .btn-secondary {{
      appearance: none;
      border: none;
      border-radius: 999px;
      padding: 10px 18px;
      font-family: inherit;
      font-size: 13px;
      font-weight: 600;
      cursor: pointer;
      text-decoration: none;
      transition: transform 100ms ease, opacity 140ms ease;
    }}
    .btn-primary {{
      background: #c77654;
      color: #fffcf7;
      box-shadow: 0 3px 0 #9f583a;
    }}
    .btn-primary:active {{
      transform: translateY(1px);
    }}
    .btn-secondary {{
      background: #efe3d5;
      color: #2c2420;
    }}
    .btn-primary:hover, .btn-secondary:hover {{
      opacity: 0.92;
    }}
    .hint {{
      margin-top: 14px;
      font-size: 11px;
      color: #8a786e;
      word-break: break-all;
    }}
  </style>
</head>
<body>
  <main class="card">
    <h1>Conectar iPad a Kandly</h1>
    <p class="subtitle">En tu iPad abre Kandly → Ajustes y escanea este código en el mismo Wi-Fi.</p>
    <div class="qr-box">{qr_svg}</div>
    <div class="meta">
      <div class="meta-row">
        <span class="meta-label">URL local</span>
        <span class="meta-val" id="lan-url">{safe_lan_url}</span>
      </div>
      <div class="meta-row">
        <span class="meta-label">Bonjour</span>
        <span class="meta-val">{safe_bonjour}</span>
      </div>
    </div>
    <div class="btn-row">
      <a class="btn-primary" href="{safe_web_url}">Abrir Kandly en el navegador</a>
      <button class="btn-secondary" id="copy-btn" type="button">Copiar URL</button>
    </div>
    <div class="hint">{safe_uri}</div>
  </main>
  <script>
    const copyBtn = document.getElementById('copy-btn');
    copyBtn.addEventListener('click', async () => {{
      const url = document.getElementById('lan-url').textContent.trim();
      try {{
        await navigator.clipboard.writeText(url);
        copyBtn.textContent = 'URL copiada';
        setTimeout(() => {{ copyBtn.textContent = 'Copiar URL'; }}, 1800);
      }} catch (_) {{
        copyBtn.textContent = 'No se pudo copiar';
      }}
    }});
  </script>
</body>
</html>
"""
        return HTMLResponse(content=page)

    @app.get("/api/desktop/flashcards", response_model=DesktopFlashcardsTodayResponse)
    def desktop_flashcards_today(
        request: Request,
        limit: int = Query(default=5, ge=1, le=20),
    ) -> DesktopFlashcardsTodayResponse:
        _require_loopback(request)
        with vault_lock:
            vault = _open_vault()
            try:
                data = vault.get_desktop_flashcards_today(limit=limit)
            finally:
                vault.close()
        return DesktopFlashcardsTodayResponse(**data)

    @app.post("/api/local-models/unload", response_model=UnloadModelsResponse)
    def unload_local_models(
        request: Request,
        body: UnloadModelsRequest | None = None,
    ) -> UnloadModelsResponse:
        _require_loopback(request)
        slot = body.slot if body is not None else "all"
        rss_before = get_process_rss_mb()
        unloaded = get_local_registry().unload_slot(slot)
        rss_after = get_process_rss_mb()
        return UnloadModelsResponse(
            ok=True,
            unloaded_slots=unloaded,
            rss_mb_before=rss_before,
            rss_mb_after=rss_after,
        )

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

    @app.post("/cards/sync-batch", response_model=SyncCardsBatchResponse)
    def sync_cards_batch(body: SyncCardsBatchRequest) -> SyncCardsBatchResponse:
        with vault_lock:
            vault = _open_vault()
            try:
                res = vault.upsert_synced_cards([c.model_dump() for c in body.cards])
            finally:
                vault.close()
        return SyncCardsBatchResponse(ok=True, **res)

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
        try:
            res = recognize_handwritten_math(
                img_bytes,
                resolved_router,
                context_hint=body.context_hint,
                local_only=body.local_only,
            )
        except RuntimeError as exc:
            raise HTTPException(status_code=503, detail=str(exc)) from exc
        return PencilToLatexResponse(**res)

    @app.post("/api/local/transcribe", response_model=LocalTranscribeResponse)
    def local_transcribe(request: Request, body: LocalTranscribeRequest) -> LocalTranscribeResponse:
        _require_loopback(request)
        try:
            audio_bytes = base64.b64decode(body.audio_base64)
        except Exception as exc:
            raise HTTPException(status_code=400, detail=f"Invalid base64 audio: {exc}") from exc
        if not audio_bytes:
            raise HTTPException(status_code=400, detail="Empty audio payload")

        mime = body.mime_type.lower()
        suffix = (
            ".webm"
            if "webm" in mime
            else (".m4a" if ("mp4" in mime or "m4a" in mime) else (".ogg" if "ogg" in mime else ".wav"))
        )
        reg = get_local_registry()
        if not reg.is_spec_available(f"local/mlx-whisper/{DEFAULT_WHISPER_MODEL}"):
            raise HTTPException(
                status_code=503,
                detail=f"Local MLX Whisper model '{DEFAULT_WHISPER_MODEL}' is not available offline.",
            )
        with tempfile.NamedTemporaryFile(suffix=suffix, delete=True) as tmp:
            tmp.write(audio_bytes)
            tmp.flush()
            text = reg.transcribe_audio(
                Path(tmp.name),
                glossary_terms=body.glossary_terms or None,
                model_id=DEFAULT_WHISPER_MODEL,
            )
        return LocalTranscribeResponse(text=text, model_id=DEFAULT_WHISPER_MODEL)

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

    @app.post("/api/pencil-bridge/{capture_id}/submit", response_model=BridgeCaptureResult)
    async def submit_bridge_capture_http(
        capture_id: str,
        request: Request,
        body: BridgeSubmitCapture,
    ) -> BridgeCaptureResult:
        token_hdr = request.headers.get("x-kandly-bridge-token", "")
        if not verify_bridge_token(token_hdr, bridge_hub.token):
            raise HTTPException(status_code=401, detail="Invalid bridge token")
        if body.capture_id != capture_id:
            body = body.model_copy(update={"capture_id": capture_id})
        try:
            return await bridge_hub.submit_capture(body)
        except KeyError as exc:
            raise HTTPException(status_code=404, detail=str(exc)) from exc
        except (ValueError, RuntimeError) as exc:
            raise HTTPException(status_code=400, detail=str(exc)) from exc

    @app.websocket("/ws/pencil-bridge")
    async def pencil_bridge_ws(
        websocket: WebSocket,
        role: str = Query(default="ipad"),
        token: str = Query(default=""),
    ) -> None:
        if not verify_bridge_token(token, bridge_hub.token):
            await websocket.close(code=1008)
            return
        if role not in ("ipad", "mac"):
            await websocket.close(code=1003)
            return
        await websocket.accept()
        if websocket.client and websocket.client.host:
            runtime.record_client_ip(websocket.client.host)

        if role == "ipad":
            await bridge_hub.register_ipad(websocket)
            try:
                while True:
                    msg = await websocket.receive_json()
                    if not isinstance(msg, dict):
                        continue
                    mtype = msg.get("type")
                    if mtype == "ping":
                        await websocket.send_json({"type": "pong"})
                    elif mtype == "submit_capture":
                        try:
                            submit = BridgeSubmitCapture.model_validate(msg)
                            res = await bridge_hub.submit_capture(submit)
                            await websocket.send_json(
                                {"type": "submit_ok", "capture_id": res.capture_id}
                            )
                        except Exception as exc:
                            await websocket.send_json({"type": "error", "detail": str(exc)})
                    elif mtype == "cancel_capture":
                        try:
                            cancel = BridgeCancelCapture.model_validate(msg)
                            await bridge_hub.cancel_capture(cancel)
                        except Exception as exc:
                            await websocket.send_json({"type": "error", "detail": str(exc)})
            except WebSocketDisconnect:
                pass
            finally:
                bridge_hub.unregister_ipad(websocket)
            return

        # role == "mac"
        active_capture_id: str | None = None
        try:
            while True:
                msg = await websocket.receive_json()
                if not isinstance(msg, dict):
                    continue
                mtype = msg.get("type")
                if mtype == "ping":
                    await websocket.send_json({"type": "pong"})
                elif mtype == "request_capture":
                    try:
                        req = BridgeRequestCapture.model_validate(msg)
                        pending = await bridge_hub.start_capture(req, mac_ws=websocket)
                        active_capture_id = pending.capture_id
                        await websocket.send_json(
                            {"type": "capture_ack", "capture_id": pending.capture_id}
                        )
                    except Exception as exc:
                        await websocket.send_json({"type": "error", "detail": str(exc)})
                elif mtype == "cancel_capture":
                    try:
                        cancel = BridgeCancelCapture.model_validate(msg)
                        await bridge_hub.cancel_capture(cancel)
                        active_capture_id = None
                    except Exception as exc:
                        await websocket.send_json({"type": "error", "detail": str(exc)})
        except WebSocketDisconnect:
            pass
        finally:
            if active_capture_id is not None:
                bridge_hub.discard_capture(active_capture_id)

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

        rel_str = str(candidate.relative_to(web_root)).replace("\\", "/")
        name = candidate.name
        if name in (
            "index.html",
            "flutter_bootstrap.js",
            "version.json",
            "kandly_sw.js",
            "flutter_service_worker.js",
        ):
            cache_control = "no-cache, must-revalidate"
        elif rel_str.startswith(("assets/", "canvaskit/", "icons/")):
            cache_control = "public, max-age=86400"
        elif name in ("main.dart.js", "sqlite3.wasm", "drift_worker.js", "flutter.js"):
            cache_control = "public, max-age=300, must-revalidate"
        else:
            cache_control = "public, max-age=300"

        return FileResponse(
            candidate,
            media_type=media_type,
            headers={"Cache-Control": cache_control},
        )

    return app


def export_openapi_schema(output_path: Path, cfg: AppConfig | None = None) -> Path:
    import json

    app = create_app(cfg=cfg)
    schema = app.openapi()
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(json.dumps(schema, indent=2) + "\n", encoding="utf-8")
    return output_path


def run_local_server(
    host: str = "127.0.0.1",
    port: int = 8765,
    runtime_state: DesktopRuntimeState | None = None,
) -> None:
    cfg = load_app_config()
    rt = runtime_state or DesktopRuntimeState(host=host, port=port)
    app = create_app(cfg=cfg, runtime_state=rt)
    logger.info("kandly_local_api_starting", host=host, port=port)
    uvicorn.run(app, host=host, port=port, log_level="info")
