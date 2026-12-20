"""Secure local WebSocket bridge: Apple Pencil (iPad) -> Mac cursor / Neovim.

Zero arbitrary command execution: accepts only strictly typed Pydantic messages
authenticated by a 24-char token stored in ~/.kandly/bridge_token (chmod 600).
"""

from __future__ import annotations

import asyncio
import base64
import contextlib
import hmac
import math
import os
import secrets
import uuid
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, Literal

import structlog
from fastapi import WebSocket
from pydantic import BaseModel, Field

from studio_worker.adapters.llm_router import LlmPort
from studio_worker.services.pencil import recognize_handwritten_math

logger = structlog.get_logger(__name__)

CaptureFormat = Literal["latex", "svg", "tikz"]
DEFAULT_TOKEN_PATH = Path.home() / ".kandly" / "bridge_token"


def get_or_create_bridge_token(token_path: Path | None = None) -> str:
    """Return KANDLY_BRIDGE_TOKEN env override or load/create ~/.kandly/bridge_token (0600)."""
    env_tok = os.environ.get("KANDLY_BRIDGE_TOKEN", "").strip()
    if env_tok:
        return env_tok
    path = token_path or DEFAULT_TOKEN_PATH
    if path.is_file():
        existing = path.read_text(encoding="utf-8").strip()
        if existing:
            return existing
    path.parent.mkdir(parents=True, exist_ok=True)
    # 18 random bytes -> 24 URL-safe chars (keeps QR V1-V6 payload compact, ~80 bytes total).
    token = secrets.token_urlsafe(18)
    path.write_text(token + "\n", encoding="utf-8")
    os.chmod(path, 0o600)
    return token


def verify_bridge_token(candidate: str | None, expected: str) -> bool:
    if not candidate or not expected:
        return False
    return hmac.compare_digest(candidate.strip(), expected.strip())


# ---------------- Typed Wire Schemas ----------------


class BridgePoint(BaseModel):
    x: float
    y: float
    p: float = 1.0


class BridgeStroke(BaseModel):
    points: list[BridgePoint] = Field(default_factory=list)
    width: float = 2.4
    color: str = "#1a1816"


class BridgeRequestCapture(BaseModel):
    type: Literal["request_capture"] = "request_capture"
    capture_id: str | None = None
    format: CaptureFormat = "latex"
    hint: str = ""
    timeout_s: float = Field(default=120.0, ge=5.0, le=300.0)


class BridgeSubmitCapture(BaseModel):
    type: Literal["submit_capture"] = "submit_capture"
    capture_id: str = Field(min_length=1)
    format: CaptureFormat = "latex"
    image_base64: str | None = None
    strokes: list[BridgeStroke] = Field(default_factory=list)
    canvas_width: float = Field(default=640.0, gt=0.0)
    canvas_height: float = Field(default=360.0, gt=0.0)
    hint: str = ""


class BridgeCancelCapture(BaseModel):
    type: Literal["cancel_capture"] = "cancel_capture"
    capture_id: str = Field(min_length=1)
    reason: str = "cancelled"


class BridgeCaptureResult(BaseModel):
    type: Literal["capture_result"] = "capture_result"
    capture_id: str
    format: CaptureFormat
    content: str
    confidence: float | None = None


# ---------------- Deterministic Vector Serializers ----------------


def _stroke_bounds(strokes: list[BridgeStroke], fallback_w: float, fallback_h: float) -> tuple[float, float, float, float]:
    xs: list[float] = []
    ys: list[float] = []
    for st in strokes:
        for pt in st.points:
            xs.append(pt.x)
            ys.append(pt.y)
    if not xs or not ys:
        return (0.0, 0.0, max(1.0, fallback_w), max(1.0, fallback_h))
    return (min(xs), min(ys), max(xs), max(ys))


def _perp_distance(pt: tuple[float, float], a: tuple[float, float], b: tuple[float, float]) -> float:
    dx = b[0] - a[0]
    dy = b[1] - a[1]
    length = math.hypot(dx, dy)
    if length <= 1e-9:
        return math.hypot(pt[0] - a[0], pt[1] - a[1])
    return abs(dy * pt[0] - dx * pt[1] + b[0] * a[1] - b[1] * a[0]) / length


def _rdp(points: list[tuple[float, float]], epsilon: float) -> list[tuple[float, float]]:
    if len(points) <= 2:
        return points
    max_dist = -1.0
    max_idx = 0
    a, b = points[0], points[-1]
    for i in range(1, len(points) - 1):
        d = _perp_distance(points[i], a, b)
        if d > max_dist:
            max_dist = d
            max_idx = i
    if max_dist > epsilon:
        left = _rdp(points[: max_idx + 1], epsilon)
        right = _rdp(points[max_idx:], epsilon)
        return left[:-1] + right
    return [a, b]


def _svg_escape_attr(val: str) -> str:
    return val.replace("&", "&amp;").replace('"', "&quot;").replace("<", "&lt;").replace(">", "&gt;")


def strokes_to_svg(
    strokes: list[BridgeStroke] | list[dict[str, Any]],
    width: float = 640.0,
    height: float = 360.0,
    *,
    padding: float = 14.0,
) -> str:
    """Serialize Apple Pencil strokes into a clean, tightly cropped Catmull-Rom SVG."""
    parsed = [
        st if isinstance(st, BridgeStroke) else BridgeStroke.model_validate(st)
        for st in strokes
    ]
    non_empty = [st for st in parsed if st.points]
    if not non_empty:
        return (
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width:.1f} {height:.1f}"></svg>'
        )

    min_x, min_y, max_x, max_y = _stroke_bounds(non_empty, width, height)
    vx = min_x - padding
    vy = min_y - padding
    vw = max(24.0, (max_x - min_x) + 2.0 * padding)
    vh = max(24.0, (max_y - min_y) + 2.0 * padding)

    elements: list[str] = []
    for st in non_empty:
        pts = st.points
        color = _svg_escape_attr(st.color or "#1a1816")
        sw = max(0.8, float(st.width))
        if len(pts) == 1:
            p = pts[0]
            r = max(0.6, sw * 0.5)
            elements.append(
                f'  <circle cx="{p.x:.2f}" cy="{p.y:.2f}" r="{r:.2f}" fill="{color}" />'
            )
            continue
        if len(pts) == 2:
            p0, p1 = pts[0], pts[1]
            d = f"M {p0.x:.2f} {p0.y:.2f} L {p1.x:.2f} {p1.y:.2f}"
        else:
            segs = [f"M {pts[0].x:.2f} {pts[0].y:.2f}"]
            for i in range(len(pts) - 1):
                p0 = pts[0] if i == 0 else pts[i - 1]
                p1 = pts[i]
                p2 = pts[i + 1]
                p3 = pts[i + 2] if i + 2 < len(pts) else pts[-1]
                c1x = p1.x + (p2.x - p0.x) / 6.0
                c1y = p1.y + (p2.y - p0.y) / 6.0
                c2x = p2.x - (p3.x - p1.x) / 6.0
                c2y = p2.y - (p3.y - p1.y) / 6.0
                segs.append(f"C {c1x:.2f} {c1y:.2f}, {c2x:.2f} {c2y:.2f}, {p2.x:.2f} {p2.y:.2f}")
            d = " ".join(segs)
        elements.append(
            f'  <path d="{d}" fill="none" stroke="{color}" stroke-width="{sw:.2f}" '
            f'stroke-linecap="round" stroke-linejoin="round" />'
        )

    body = "\n".join(elements)
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{vx:.1f} {vy:.1f} {vw:.1f} {vh:.1f}" '
        f'width="{vw:.0f}" height="{vh:.0f}">\n{body}\n</svg>'
    )


def strokes_to_tikz(
    strokes: list[BridgeStroke] | list[dict[str, Any]],
    width: float = 640.0,
    height: float = 360.0,
    *,
    target_width_cm: float = 6.0,
    epsilon: float = 2.0,
) -> str:
    """Serialize Apple Pencil strokes into simplified TikZ paths (Cartesian Y-up coordinates)."""
    parsed = [
        st if isinstance(st, BridgeStroke) else BridgeStroke.model_validate(st)
        for st in strokes
    ]
    non_empty = [st for st in parsed if st.points]
    if not non_empty:
        return "\\begin{tikzpicture}[line cap=round, line join=round]\n\\end{tikzpicture}"

    min_x, min_y, max_x, max_y = _stroke_bounds(non_empty, width, height)
    span_x = max(1.0, max_x - min_x)
    span_y = max(1.0, max_y - min_y)
    scale = target_width_cm / max(span_x, span_y)

    lines: list[str] = ["\\begin{tikzpicture}[line cap=round, line join=round]"]
    for st in non_empty:
        raw_pts = [(p.x, p.y) for p in st.points]
        if len(raw_pts) == 1:
            tx = (raw_pts[0][0] - min_x) * scale
            ty = (max_y - raw_pts[0][1]) * scale
            lines.append(f"  \\fill ({tx:.2f}, {ty:.2f}) circle (0.04);")
            continue
        simplified = _rdp(raw_pts, epsilon=epsilon)
        coords = [
            f"({(px - min_x) * scale:.2f}, {(max_y - py) * scale:.2f})"
            for px, py in simplified
        ]
        if len(coords) >= 2:
            lines.append("  \\draw[thick] " + " -- ".join(coords) + ";")
    lines.append("\\end{tikzpicture}")
    return "\n".join(lines)


# ---------------- Hub ----------------


@dataclass(slots=True)
class _PendingCapture:
    capture_id: str
    format: CaptureFormat
    hint: str
    mac_ws: WebSocket | None = None
    future: asyncio.Future[BridgeCaptureResult | BridgeCancelCapture] = field(
        default_factory=lambda: asyncio.get_running_loop().create_future()
    )


class PencilBridgeHub:
    """In-memory WebSocket hub pairing Mac capture requests with connected iPad clients."""

    def __init__(self, router: LlmPort, token: str) -> None:
        self.router = router
        self.token = token
        self._ipad_clients: set[WebSocket] = set()
        self._pending: dict[str, _PendingCapture] = {}

    def status(self) -> dict[str, int]:
        return {
            "ipad_clients": len(self._ipad_clients),
            "pending_captures": len(self._pending),
        }

    async def register_ipad(self, ws: WebSocket) -> None:
        self._ipad_clients.add(ws)
        logger.info("pencil_bridge_ipad_connected", count=len(self._ipad_clients))

    def unregister_ipad(self, ws: WebSocket) -> None:
        self._ipad_clients.discard(ws)
        logger.info("pencil_bridge_ipad_disconnected", count=len(self._ipad_clients))

    async def start_capture(
        self,
        req: BridgeRequestCapture,
        *,
        mac_ws: WebSocket | None = None,
    ) -> _PendingCapture:
        if not self._ipad_clients:
            raise RuntimeError("No hay ningún iPad conectado al puente Kandly.")
        cid = req.capture_id or str(uuid.uuid4())
        pending = _PendingCapture(
            capture_id=cid,
            format=req.format,
            hint=req.hint,
            mac_ws=mac_ws,
        )
        self._pending[cid] = pending

        payload = {
            "type": "request_capture",
            "capture_id": cid,
            "format": req.format,
            "hint": req.hint,
        }
        dead: list[WebSocket] = []
        sent = 0
        for ipad_ws in list(self._ipad_clients):
            try:
                await ipad_ws.send_json(payload)
                sent += 1
            except Exception:
                dead.append(ipad_ws)
        for ws_dead in dead:
            self._ipad_clients.discard(ws_dead)

        if sent == 0:
            self._pending.pop(cid, None)
            raise RuntimeError("No hay ningún iPad activo disponible para recibir la captura.")
        return pending

    async def _build_result(self, submit: BridgeSubmitCapture, fallback_hint: str) -> BridgeCaptureResult:
        fmt = submit.format
        if fmt == "svg":
            svg = strokes_to_svg(submit.strokes, submit.canvas_width, submit.canvas_height)
            return BridgeCaptureResult(
                capture_id=submit.capture_id,
                format="svg",
                content=svg,
                confidence=1.0,
            )
        if fmt == "tikz":
            tikz = strokes_to_tikz(submit.strokes, submit.canvas_width, submit.canvas_height)
            return BridgeCaptureResult(
                capture_id=submit.capture_id,
                format="tikz",
                content=tikz,
                confidence=1.0,
            )

        # latex mode -> strictly offline ONNX math OCR
        if not submit.image_base64:
            raise ValueError("image_base64 es obligatorio para el formato 'latex'.")
        img_bytes = base64.b64decode(submit.image_base64)
        hint = submit.hint or fallback_hint
        res = await asyncio.to_thread(
            recognize_handwritten_math,
            img_bytes,
            self.router,
            hint,
            local_only=True,
        )
        return BridgeCaptureResult(
            capture_id=submit.capture_id,
            format="latex",
            content=str(res.get("latex", "")),
            confidence=float(res.get("confidence", 0.0)),
        )

    async def submit_capture(self, submit: BridgeSubmitCapture) -> BridgeCaptureResult:
        pending = self._pending.pop(submit.capture_id, None)
        if pending is None:
            raise KeyError(f"Captura desconocida o expirada: {submit.capture_id}")
        result = await self._build_result(submit, fallback_hint=pending.hint)
        if not pending.future.done():
            pending.future.set_result(result)
        if pending.mac_ws is not None:
            with contextlib.suppress(Exception):
                await pending.mac_ws.send_json(result.model_dump())
        return result

    async def cancel_capture(self, cancel: BridgeCancelCapture) -> bool:
        pending = self._pending.pop(cancel.capture_id, None)
        if pending is None:
            return False
        if not pending.future.done():
            pending.future.set_result(cancel)
        if pending.mac_ws is not None:
            with contextlib.suppress(Exception):
                await pending.mac_ws.send_json(cancel.model_dump())
        return True

    def discard_capture(self, capture_id: str) -> None:
        self._pending.pop(capture_id, None)
