"""Tests for Phase 1 desktop summary API, loopback guard, LAN tracking, and model unload."""

from __future__ import annotations

from datetime import UTC, datetime, timedelta
from pathlib import Path
from typing import Any
from unittest.mock import patch

from fastapi.testclient import TestClient
from studio_worker.adapters.local_models import LocalModelRegistry
from studio_worker.adapters.obsidian_pdf_materializer import materialize_notebook
from studio_worker.adapters.vault_sqlite import VaultRepository
from studio_worker.config import (
    AppConfig,
    NotificationsConfig,
    PathsConfig,
    SourcesConfig,
    StudyConfig,
)
from studio_worker.domain.fsrs import create_initial_fsrs_state
from studio_worker.entrypoints.api import DesktopRuntimeState, create_app


class _StubRouter:
    def has_ready_model(self, role: str) -> bool:
        return False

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


def _make_app_and_vault(tmp_path: Path) -> tuple[TestClient, DesktopRuntimeState, Path]:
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
    vault = VaultRepository(vault_dir)
    doc = vault.create_studio_notebook(
        title="Geometría Simpléctica",
        subject_area="mathematics",
        language="es",
    )
    materialize_notebook(vault, str(doc["id"]), generate_pdf=True)

    c_id = vault.insert_concept(
        str(doc["id"]),
        None,
        "Forma simpléctica",
        "mathematics",
        "es",
        r"d\omega = 0",
        0.9,
        [1.0, 0.0],
    )
    due_fsrs = create_initial_fsrs_state(now=datetime.now(UTC) - timedelta(hours=2))
    vault.insert_card(
        {
            "id": "aaaaaaaa-1111-4111-8111-111111111111",
            "concept_id": c_id,
            "archetype": "oral_synthesis",
            "language": "es",
            "title": "Cerradura de la forma simpléctica",
            "prompt_latex": "¿Qué significa $d\\omega = 0$?",
            "formal_synthesis_latex": "Es una 2-forma cerrada y no degenerada.",
            "atomic_rubric": {
                "propositions": [
                    {"id": "p1", "statement": "Cerrada", "required": True, "weight": 1.0}
                ]
            },
            "glossary_terms": ["simpléctica"],
            "status": "active",
            "scheduled_release_date": "2026-12-12",
        },
        due_fsrs,
    )
    vault.close()

    rt = DesktopRuntimeState(
        host="0.0.0.0",
        port=8765,
        bonjour_active=True,
        bonjour_service_name="Kandly (TestMac)",
    )
    client = TestClient(create_app(cfg=cfg, router=_StubRouter(), runtime_state=rt))
    return client, rt, vault_dir


def test_desktop_summary_payload_and_loopback_guard(tmp_path: Path) -> None:
    client, rt, _ = _make_app_and_vault(tmp_path)

    resp = client.get("/api/desktop/summary?recent_limit=3")
    assert resp.status_code == 200
    data = resp.json()

    assert data["worker"]["ok"] is True
    assert data["worker"]["port"] == 8765
    assert data["worker"]["rss_mb"] > 0
    assert data["bonjour"]["active"] is True
    assert data["bonjour"]["service_name"] == "Kandly (TestMac)"
    assert data["ipad"]["connected_recently"] is False
    assert data["fsrs"]["due_today"] == 1
    assert data["fsrs"]["next_due_title"] == "Cerradura de la forma simpléctica"
    assert len(data["recent_notebooks"]) == 1
    nb = data["recent_notebooks"][0]
    assert nb["title"] == "Geometría Simpléctica"
    assert nb["materialized"] is True
    assert nb["paths"]["pdf"].endswith(".pdf")
    assert nb["paths"]["markdown"].endswith(".md")
    assert nb["paths"]["latex"].endswith(".tex")

    # Simulate LAN iPad hit -> updates connected_recently passively
    rt.record_client_ip("192.168.1.42")
    data2 = client.get("/api/desktop/summary").json()
    assert data2["ipad"]["connected_recently"] is True
    assert data2["ipad"]["last_client_ip"] == "192.168.1.42"

    # Forwarded non-loopback requests must be rejected with 403
    r_lan = client.get("/api/desktop/summary", headers={"X-Forwarded-For": "192.168.1.42"})
    assert r_lan.status_code == 403

    r_unload_lan = client.post(
        "/api/local-models/unload",
        json={"slot": "all"},
        headers={"X-Forwarded-For": "192.168.1.42"},
    )
    assert r_unload_lan.status_code == 403


def test_local_models_unload_endpoint(tmp_path: Path) -> None:
    client, _, _ = _make_app_and_vault(tmp_path)
    reg = LocalModelRegistry(ttl_seconds=240.0)

    class _FakeSlot:
        def __init__(self) -> None:
            self.model_id = "fake"
            self.is_loaded = True

        def unload(self) -> None:
            self.is_loaded = False

    reg._math_ocr = _FakeSlot()  # type: ignore[assignment]
    reg._last_used["math_ocr"] = 1.0

    with patch("studio_worker.entrypoints.api.get_local_registry", return_value=reg):
        resp = client.post("/api/local-models/unload", json={"slot": "math_ocr"})
        assert resp.status_code == 200
        body = resp.json()
        assert body["ok"] is True
        assert body["unloaded_slots"] == ["math_ocr"]
        assert body["rss_mb_before"] > 0
        assert body["rss_mb_after"] > 0


def test_desktop_qr_page_and_loopback_guard(tmp_path: Path) -> None:
    client, _, _ = _make_app_and_vault(tmp_path)

    resp = client.get("/api/desktop/qr")
    assert resp.status_code == 200
    assert "text/html" in resp.headers.get("content-type", "")
    assert "<svg" in resp.text
    assert "shape-rendering" in resp.text
    assert "http://" in resp.text

    r_lan = client.get("/api/desktop/qr", headers={"X-Forwarded-For": "192.168.1.42"})
    assert r_lan.status_code == 403


def test_desktop_flashcards_today_and_loopback_guard(tmp_path: Path) -> None:
    client, _, _ = _make_app_and_vault(tmp_path)

    resp = client.get("/api/desktop/flashcards?limit=5")
    assert resp.status_code == 200
    data = resp.json()
    assert data["due_today"] == 1
    assert data["reviewed_today"] == 0
    assert data["unique_reviewed_today"] == 0
    assert data["active_total"] == 1
    assert len(data["due_cards"]) == 1
    assert data["due_cards"][0]["title"] == "Cerradura de la forma simpléctica"
    assert data["ratings_today"] == {"again": 0, "hard": 0, "good": 0, "easy": 0}

    r_lan = client.get("/api/desktop/flashcards", headers={"X-Forwarded-For": "192.168.1.42"})
    assert r_lan.status_code == 403


def test_cards_sync_batch_and_web_cache_headers(tmp_path: Path) -> None:
    web_dir = tmp_path / "study_app" / "build" / "web"
    web_dir.mkdir(parents=True)
    (web_dir / "index.html").write_text("<html>ok</html>", encoding="utf-8")
    assets_dir = web_dir / "assets"
    assets_dir.mkdir()
    (assets_dir / "font.ttf").write_bytes(b"font")

    client, _, _ = _make_app_and_vault(tmp_path)

    payload = {
        "cards": [
            {
                "id": "bbbbbbbb-2222-4222-8222-222222222222",
                "title": "Teorema de Stokes",
                "archetype": "oral_synthesis",
                "language": "es",
                "subject_area": "mathematics",
                "notebook_title": "Cálculo Vectorial",
                "prompt_latex": r"¿Qué establece $\int_{\partial\Sigma} \omega = \int_\Sigma d\omega$?",
                "formal_synthesis_latex": "Relaciona la integral de frontera con la derivada exterior.",
                "atomic_rubric": {"propositions": []},
                "glossary_terms": ["Stokes"],
            }
        ]
    }
    r1 = client.post("/cards/sync-batch", json=payload)
    assert r1.status_code == 200
    assert r1.json()["synced_count"] == 1
    assert r1.json()["skipped_count"] == 0

    r2 = client.post("/cards/sync-batch", json=payload)
    assert r2.status_code == 200
    assert r2.json()["synced_count"] == 0
    assert r2.json()["skipped_count"] == 1

    cards_resp = client.get("/cards")
    assert cards_resp.status_code == 200
    titles = [c["title"] for c in cards_resp.json()["cards"]]
    assert "Teorema de Stokes" in titles

    fc_resp = client.get("/api/desktop/flashcards?limit=5")
    assert fc_resp.status_code == 200
    assert fc_resp.json()["due_today"] == 2

    idx_resp = client.get("/")
    assert idx_resp.status_code == 200
    assert "no-cache" in idx_resp.headers.get("cache-control", "")

    asset_resp = client.get("/assets/font.ttf")
    assert asset_resp.status_code == 200
    assert "max-age=86400" in asset_resp.headers.get("cache-control", "")
