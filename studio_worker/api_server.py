"""Local HTTP mirror server matching Supabase Edge Function & data contracts."""

from __future__ import annotations

import base64
import json
import mimetypes
import tempfile
import threading
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import Any
from urllib.parse import urlparse

from studio_worker.agents.evaluator import evaluate_answer
from studio_worker.agents.pencil import recognize_handwritten_math
from studio_worker.agents.router import ModelRouter
from studio_worker.config import AppConfig, load_app_config
from studio_worker.db.local_vault import LocalVault
from studio_worker.pedagogy.fsrs_scheduler import apply_fsrs_review


class LocalMirrorServer:
    """Thread-safe local API mirror for study_app development and offline Mac usage."""

    def __init__(self, cfg: AppConfig, host: str = "127.0.0.1", port: int = 8765) -> None:
        self.cfg = cfg
        self.host = host
        self.port = port
        self.router = ModelRouter()
        self._lock = threading.Lock()
        self._httpd = ThreadingHTTPServer((host, port), self._make_handler())

    @property
    def server_port(self) -> int:
        return int(self._httpd.server_address[1])

    def _open_vault(self) -> LocalVault:
        return LocalVault(self.cfg.paths.vault_dir)

    def _make_handler(self) -> type[BaseHTTPRequestHandler]:
        mirror = self

        class Handler(BaseHTTPRequestHandler):
            def log_message(self, format: str, *args: Any) -> None:  # noqa: A002
                return

            def _send_cors(self) -> None:
                self.send_header("Access-Control-Allow-Origin", "*")
                self.send_header("Access-Control-Allow-Headers", "authorization, x-client-info, apikey, content-type")
                self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")

            def _send_json(self, payload: Any, status: int = 200) -> None:
                body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
                self.send_response(status)
                self._send_cors()
                self.send_header("Content-Type", "application/json; charset=utf-8")
                self.send_header("Content-Length", str(len(body)))
                self.end_headers()
                self.wfile.write(body)

            def _read_json(self) -> dict[str, Any]:
                length = int(self.headers.get("Content-Length", "0"))
                raw = self.rfile.read(length) if length > 0 else b"{}"
                return json.loads(raw.decode("utf-8"))

            def do_OPTIONS(self) -> None:  # noqa: N802
                self.send_response(HTTPStatus.NO_CONTENT)
                self._send_cors()
                self.end_headers()

            def do_GET(self) -> None:  # noqa: N802
                parsed = urlparse(self.path)
                path = parsed.path

                if path == "/health":
                    with mirror._lock:
                        vault = mirror._open_vault()
                        try:
                            cards = vault.list_cards()
                        finally:
                            vault.close()
                    self._send_json({"ok": True, "mode": "local_vault", "cards_count": len(cards)})
                    return

                if path == "/cards":
                    with mirror._lock:
                        vault = mirror._open_vault()
                        try:
                            cards = vault.list_cards()
                        finally:
                            vault.close()
                    out = []
                    for c in cards:
                        cid = c["id"]
                        item = dict(c)
                        for key in ("front_svg", "back_svg", "front_png", "back_png"):
                            p_val = c.get(f"{key}_path")
                            item[f"{key}_url"] = (
                                f"/graphics/{cid}/{Path(p_val).name}"
                                if p_val and Path(p_val).exists()
                                else None
                            )
                        out.append(item)
                    self._send_json({"cards": out})
                    return

                if path.startswith("/graphics/"):
                    parts = path.strip("/").split("/")
                    if len(parts) != 3:
                        self._send_json({"error": "Invalid graphic path"}, 400)
                        return
                    _, card_id, filename = parts
                    if ".." in card_id or ".." in filename:
                        self._send_json({"error": "Forbidden"}, 403)
                        return
                    file_path = mirror.cfg.paths.vault_dir / "graphics" / "cards" / card_id / filename
                    if not file_path.exists():
                        self._send_json({"error": "Graphic not found"}, 404)
                        return
                    data = file_path.read_bytes()
                    ctype = "image/svg+xml" if filename.endswith(".svg") else "image/png"
                    self.send_response(200)
                    self._send_cors()
                    self.send_header("Content-Type", ctype)
                    self.send_header("Content-Length", str(len(data)))
                    self.end_headers()
                    self.wfile.write(data)
                    return

                web_root = (mirror.cfg.repo_root / "study_app" / "build" / "web").resolve()
                if web_root.exists():
                    rel = path.lstrip("/") or "index.html"
                    candidate = (web_root / rel).resolve()
                    if not str(candidate).startswith(str(web_root)) or not candidate.is_file():
                        candidate = web_root / "index.html"
                    if candidate.is_file():
                        data = candidate.read_bytes()
                        ctype, _ = mimetypes.guess_type(str(candidate))
                        self.send_response(200)
                        self._send_cors()
                        self.send_header("Content-Type", ctype or "application/octet-stream")
                        self.send_header("Content-Length", str(len(data)))
                        self.end_headers()
                        self.wfile.write(data)
                        return

                self._send_json({"error": "Not found"}, 404)

            def do_POST(self) -> None:  # noqa: N802
                parsed = urlparse(self.path)
                path = parsed.path

                if path == "/functions/v1/pencil-to-latex":
                    try:
                        body = self._read_json()
                        img_b64 = body.get("image_base64", "")
                        if not img_b64:
                            self._send_json({"error": "image_base64 is required"}, 400)
                            return
                        img_bytes = base64.b64decode(img_b64)
                        res = recognize_handwritten_math(
                            img_bytes,
                            mirror.router,
                            context_hint=str(body.get("context_hint", "")),
                        )
                        self._send_json(res)
                    except Exception as exc:
                        self._send_json({"error": str(exc)}, 500)
                    return

                if path == "/functions/v1/evaluate-answer":
                    try:
                        body = self._read_json()
                        card_id = str(body.get("card_id", ""))
                        confidence = int(body.get("confidence_level", 2))
                        attempt = int(body.get("attempt_count", 1))
                        audio_b64 = body.get("audio_base64")

                        with mirror._lock:
                            vault = mirror._open_vault()
                            try:
                                card = vault.get_card_by_prefix(card_id)
                                if card is None:
                                    self._send_json({"error": "Card not found"}, 404)
                                    return
                                if audio_b64:
                                    mime = str(body.get("audio_mime_type", "audio/wav")).lower()
                                    suffix = (
                                        ".webm"
                                        if "webm" in mime
                                        else (".m4a" if ("mp4" in mime or "m4a" in mime) else (".ogg" if "ogg" in mime else ".wav"))
                                    )
                                    with tempfile.NamedTemporaryFile(suffix=suffix, delete=True) as tmp:
                                        tmp.write(base64.b64decode(audio_b64))
                                        tmp.flush()
                                        res = evaluate_answer(
                                            card=card,
                                            confidence_level=confidence,
                                            attempt_count=attempt,
                                            router=mirror.router,
                                            vault=vault,
                                            student_text=str(body.get("student_text", "")),
                                            scratchpad_latex=str(body.get("scratchpad_latex", "")),
                                            audio_path=Path(tmp.name),
                                            prior_socratic_question=body.get("prior_socratic_question"),
                                            desired_retention=mirror.cfg.study.target_retention,
                                        )
                                else:
                                    res = evaluate_answer(
                                        card=card,
                                        confidence_level=confidence,
                                        attempt_count=attempt,
                                        router=mirror.router,
                                        vault=vault,
                                        student_text=str(body.get("student_text", "")),
                                        scratchpad_latex=str(body.get("scratchpad_latex", "")),
                                        prior_socratic_question=body.get("prior_socratic_question"),
                                        desired_retention=mirror.cfg.study.target_retention,
                                    )
                            finally:
                                vault.close()
                        self._send_json(res)
                    except Exception as exc:
                        self._send_json({"error": str(exc)}, 500)
                    return

                if path.startswith("/cards/") and path.endswith("/rate"):
                    parts = path.strip("/").split("/")
                    if len(parts) != 3:
                        self._send_json({"error": "Invalid rate path"}, 400)
                        return
                    card_id = parts[1]
                    try:
                        body = self._read_json()
                        rating = int(body.get("rating", 3))
                        with mirror._lock:
                            vault = mirror._open_vault()
                            try:
                                card = vault.get_card_by_prefix(card_id)
                                if card is None:
                                    self._send_json({"error": "Card not found"}, 404)
                                    return
                                current_fsrs = {
                                    "state_dict": card["fsrs_state_dict"],
                                    "reps": card.get("reps", 0),
                                    "lapses": card.get("lapses", 0),
                                }
                                new_fsrs = apply_fsrs_review(
                                    current_fsrs,
                                    rating,
                                    desired_retention=mirror.cfg.study.target_retention,
                                )
                                vault._conn.execute(
                                    """
                                    UPDATE fsrs_states
                                    SET state_json = ?, due = ?, stability = ?, difficulty = ?, reps = ?, lapses = ?, last_review = ?
                                    WHERE card_id = ?
                                    """,
                                    (
                                        json.dumps(new_fsrs["state_dict"]),
                                        new_fsrs["due"],
                                        new_fsrs.get("stability"),
                                        new_fsrs.get("difficulty"),
                                        new_fsrs.get("reps", 0),
                                        new_fsrs.get("lapses", 0),
                                        new_fsrs.get("last_review"),
                                        card["id"],
                                    ),
                                )
                                vault._conn.commit()
                            finally:
                                vault.close()
                        self._send_json({
                            "ok": True,
                            "card_id": card["id"],
                            "rating": rating,
                            "next_due": new_fsrs["due"],
                        })
                    except Exception as exc:
                        self._send_json({"error": str(exc)}, 500)
                    return

                self._send_json({"error": "Not found"}, 404)

        return Handler

    def serve_forever(self) -> None:
        self._httpd.serve_forever()

    def shutdown(self) -> None:
        self._httpd.shutdown()
        self._httpd.server_close()


def run_local_server(host: str = "127.0.0.1", port: int = 8765) -> None:
    cfg = load_app_config()
    srv = LocalMirrorServer(cfg=cfg, host=host, port=port)
    print(f"Kandly local mirror API listening on http://{host}:{srv.server_port}")
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        print("\nShutting down local mirror API...")
        srv.shutdown()
