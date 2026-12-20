"""Tests for Phase 3 WebSocket Pencil bridge, token auth, and SVG/TikZ serialization."""

from __future__ import annotations

import base64
from pathlib import Path
from typing import Any
from unittest.mock import patch

import pytest
from fastapi.testclient import TestClient
from starlette.websockets import WebSocketDisconnect
from studio_worker.adapters.terminal_qr import build_kandly_connect_uri, build_qr_matrix
from studio_worker.config import (
    AppConfig,
    NotificationsConfig,
    PathsConfig,
    SourcesConfig,
    StudyConfig,
)
from studio_worker.entrypoints.api import create_app
from studio_worker.services.pencil_bridge import (
    get_or_create_bridge_token,
    strokes_to_svg,
    strokes_to_tikz,
)


class _StubBridgeRouter:
    def has_ready_model(self, role: str) -> bool:
        return role == "math_ocr"

    def complete_json(self, role: str, system_prompt: str, user_prompt: str) -> dict[str, Any]:
        return {}

    def inspect_image_json(
        self, role: str, image_path: Path, system_prompt: str, user_prompt: str
    ) -> dict[str, Any]:
        return {}

    def transcribe_audio(self, audio_path: Path, glossary_terms: list[str] | None = None) -> str:
        return ""

    def embed_texts(self, texts: list[str], role: str = "embeddings") -> list[list[float]]:
        return []


def _setup_bridge_app(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> tuple[TestClient, str]:
    token = "test-bridge-token-123456"
    monkeypatch.setenv("KANDLY_BRIDGE_TOKEN", token)
    vault_dir = tmp_path / "vault"
    cfg = AppConfig(
        repo_root=tmp_path,
        sources=SourcesConfig(collanote_dir=tmp_path / "cnote", inbox_pdfs_dir=tmp_path / "pdf"),
        study=StudyConfig(max_new_cards_per_day=10, interleaving_ratio=0.25, target_retention=0.90),
        paths=PathsConfig(
            vault_dir=vault_dir,
            core_styles_dir=tmp_path / "styles",
            state_db=vault_dir / ".state.sqlite",
        ),
        notifications=NotificationsConfig(),
    )
    client = TestClient(create_app(cfg=cfg, router=_StubBridgeRouter()))
    return client, token


def test_bridge_token_creation_and_qr_length(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.delenv("KANDLY_BRIDGE_TOKEN", raising=False)
    tok_file = tmp_path / ".kandly" / "bridge_token"
    tok1 = get_or_create_bridge_token(tok_file)
    tok2 = get_or_create_bridge_token(tok_file)
    assert tok1 == tok2
    assert len(tok1) == 24
    uri = build_kandly_connect_uri("192.168.100.255", 8765, token=tok1)
    assert f"token={tok1}" in uri
    # Must still fit cleanly inside pure-Python QR encoder V1-V6.
    matrix = build_qr_matrix(uri)
    assert len(matrix) in (21, 25, 29, 33, 37, 41)


def test_strokes_to_svg_and_tikz() -> None:
    strokes = [
        {
            "points": [
                {"x": 10.0, "y": 10.0, "p": 1.0},
                {"x": 60.0, "y": 10.0, "p": 1.0},
                {"x": 110.0, "y": 10.0, "p": 1.0},
                {"x": 110.0, "y": 60.0, "p": 1.0},
            ],
            "width": 2.5,
            "color": "#1a1816",
        }
    ]
    svg = strokes_to_svg(strokes, width=200.0, height=200.0)
    assert svg.startswith('<svg xmlns="http://www.w3.org/2000/svg"')
    assert "<path " in svg
    assert svg.endswith("</svg>")

    tikz = strokes_to_tikz(strokes, width=200.0, height=200.0, target_width_cm=4.0)
    assert tikz.startswith("\\begin{tikzpicture}")
    assert "\\draw[thick]" in tikz
    assert tikz.endswith("\\end{tikzpicture}")


def test_bridge_ws_auth_and_full_roundtrip(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> None:
    client, token = _setup_bridge_app(tmp_path, monkeypatch)

    # Reject invalid token on WebSocket
    with pytest.raises(WebSocketDisconnect), client.websocket_connect(
        "/ws/pencil-bridge?role=ipad&token=wrong"
    ):
        pass

    # Reject invalid token on HTTP submit
    r_unauth = client.post(
        "/api/pencil-bridge/cap-1/submit",
        json={"capture_id": "cap-1", "format": "svg", "strokes": []},
        headers={"X-Kandly-Bridge-Token": "wrong"},
    )
    assert r_unauth.status_code == 401

    # Request without connected iPad returns error frame
    with client.websocket_connect(f"/ws/pencil-bridge?role=mac&token={token}") as mac_ws:
        mac_ws.send_json({"type": "request_capture", "format": "latex"})
        err_msg = mac_ws.receive_json()
        assert err_msg["type"] == "error"

    class _FakeReg:
        @staticmethod
        def is_spec_available(spec: str) -> bool:
            return spec.startswith("local/onnx-math-ocr/")

        @staticmethod
        def recognize_math(image_source: Path | bytes, *, model_id: str = "") -> dict[str, Any]:
            return {"latex": r"\int_0^1 x\,dx = \frac{1}{2}", "confidence": 0.96}

    with (
        patch("studio_worker.services.pencil.get_local_registry", return_value=_FakeReg()),
        client.websocket_connect(f"/ws/pencil-bridge?role=ipad&token={token}") as ipad_ws,
        client.websocket_connect(f"/ws/pencil-bridge?role=mac&token={token}") as mac_ws,
    ):
        # Verify desktop summary sees connected bridge iPad
        summary = client.get("/api/desktop/summary").json()
        assert summary["bridge"]["ipad_clients"] == 1
        assert summary["ipad"]["bridge_connected"] is True
        assert summary["ipad"]["connected_recently"] is True

        # 1. LaTeX roundtrip
        mac_ws.send_json({"type": "request_capture", "format": "latex", "hint": "calculus"})
        ack = mac_ws.receive_json()
        assert ack["type"] == "capture_ack"
        cid = ack["capture_id"]

        req_on_ipad = ipad_ws.receive_json()
        assert req_on_ipad["type"] == "request_capture"
        assert req_on_ipad["capture_id"] == cid
        assert req_on_ipad["format"] == "latex"

        ipad_ws.send_json(
            {
                "type": "submit_capture",
                "capture_id": cid,
                "format": "latex",
                "image_base64": base64.b64encode(b"fake-png").decode("ascii"),
            }
        )
        submit_ok = ipad_ws.receive_json()
        assert submit_ok["type"] == "submit_ok"
        result = mac_ws.receive_json()
        assert result["type"] == "capture_result"
        assert result["content"] == r"\int_0^1 x\,dx = \frac{1}{2}"

        # 2. TikZ roundtrip via HTTP submit fallback
        mac_ws.send_json({"type": "request_capture", "format": "tikz"})
        cid2 = mac_ws.receive_json()["capture_id"]
        _ = ipad_ws.receive_json()
        r_http = client.post(
            f"/api/pencil-bridge/{cid2}/submit",
            json={
                "capture_id": cid2,
                "format": "tikz",
                "strokes": [{"points": [{"x": 0, "y": 0}, {"x": 50, "y": 50}]}],
            },
            headers={"X-Kandly-Bridge-Token": token},
        )
        assert r_http.status_code == 200
        res2 = mac_ws.receive_json()
        assert res2["type"] == "capture_result"
        assert "\\begin{tikzpicture}" in res2["content"]

        # 3. Cancel roundtrip
        mac_ws.send_json({"type": "request_capture", "format": "svg"})
        cid3 = mac_ws.receive_json()["capture_id"]
        _ = ipad_ws.receive_json()
        ipad_ws.send_json({"type": "cancel_capture", "capture_id": cid3, "reason": "user"})
        cancelled = mac_ws.receive_json()
        assert cancelled["type"] == "cancel_capture"
        assert cancelled["capture_id"] == cid3
