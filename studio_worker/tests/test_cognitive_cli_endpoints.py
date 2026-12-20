"""Tests for Phase 2 offline cognitive CLI endpoints (local_only OCR, search paths, local Whisper)."""

from __future__ import annotations

import base64
import importlib.util
from pathlib import Path
from typing import Any
from unittest.mock import patch

from fastapi.testclient import TestClient
from studio_worker.adapters.obsidian_pdf_materializer import materialize_notebook
from studio_worker.adapters.vault_sqlite import VaultRepository
from studio_worker.config import (
    AppConfig,
    NotificationsConfig,
    PathsConfig,
    SourcesConfig,
    StudyConfig,
)
from studio_worker.entrypoints.api import create_app


class _CloudTrapRouter:
    def __init__(self) -> None:
        self.cloud_called = False

    def has_ready_model(self, role: str) -> bool:
        return role in ("math_ocr", "vision_realtime", "embeddings")

    def complete_json(self, role: str, system_prompt: str, user_prompt: str) -> dict[str, Any]:
        self.cloud_called = True
        return {}

    def inspect_image_json(
        self, role: str, image_path: Path, system_prompt: str, user_prompt: str
    ) -> dict[str, Any]:
        self.cloud_called = True
        return {"latex": "CLOUD", "confidence": 1.0}

    def transcribe_audio(self, audio_path: Path, glossary_terms: list[str] | None = None) -> str:
        self.cloud_called = True
        return "CLOUD"

    def embed_texts(self, texts: list[str], role: str = "embeddings") -> list[list[float]]:
        return []


def _setup_client(tmp_path: Path) -> tuple[TestClient, _CloudTrapRouter]:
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
        title="Electromagnetismo",
        subject_area="physics",
        language="es",
    )
    page_id = str(doc["pages"][0]["id"])
    vault.update_page_ocr_and_embedding(page_id, "Ley de Gauss y divergencia del campo eléctrico")
    materialize_notebook(vault, str(doc["id"]), generate_pdf=True)
    vault.close()

    router = _CloudTrapRouter()
    return TestClient(create_app(cfg=cfg, router=router)), router


def test_pencil_to_latex_local_only_never_calls_cloud(tmp_path: Path) -> None:
    client, router = _setup_client(tmp_path)
    img_b64 = base64.b64encode(b"fake-png").decode("ascii")

    class _FakeReg:
        @staticmethod
        def is_spec_available(spec: str) -> bool:
            return spec.startswith("local/onnx-math-ocr/")

        @staticmethod
        def recognize_math(image_source: Path | bytes, *, model_id: str = "") -> dict[str, Any]:
            return {"latex": r"\nabla \cdot \mathbf{E} = \rho / \varepsilon_0", "confidence": 0.94}

    with patch("studio_worker.services.pencil.get_local_registry", return_value=_FakeReg()):
        resp = client.post(
            "/functions/v1/pencil-to-latex",
            json={"image_base64": img_b64, "local_only": True},
        )
    assert resp.status_code == 200
    assert router.cloud_called is False
    assert resp.json()["latex"] == r"\nabla \cdot \mathbf{E} = \rho / \varepsilon_0"

    # When local ONNX is unavailable, local_only must fail with 503 instead of calling cloud.
    class _MissingReg:
        @staticmethod
        def is_spec_available(spec: str) -> bool:
            return False

    with patch("studio_worker.services.pencil.get_local_registry", return_value=_MissingReg()):
        resp_miss = client.post(
            "/functions/v1/pencil-to-latex",
            json={"image_base64": img_b64, "local_only": True},
        )
    assert resp_miss.status_code == 503
    assert router.cloud_called is False


def test_search_notebooks_paths_restricted_to_loopback(tmp_path: Path) -> None:
    client, _ = _setup_client(tmp_path)

    r_local = client.get("/search/notebooks?q=Gauss&include_paths=true")
    assert r_local.status_code == 200
    hits = r_local.json()["hits"]
    assert len(hits) == 1
    assert hits[0]["pdf_path"].endswith(".pdf")
    assert hits[0]["markdown_path"].endswith(".md")
    assert hits[0]["latex_path"].endswith(".tex")

    r_lan = client.get(
        "/search/notebooks?q=Gauss&include_paths=true",
        headers={"X-Forwarded-For": "192.168.1.90"},
    )
    assert r_lan.status_code == 200
    lan_hits = r_lan.json()["hits"]
    assert len(lan_hits) == 1
    assert lan_hits[0]["pdf_path"] is None
    assert lan_hits[0]["markdown_path"] is None


def test_local_transcribe_endpoint_loopback_and_offline(tmp_path: Path) -> None:
    client, router = _setup_client(tmp_path)
    audio_b64 = base64.b64encode(b"RIFFfakewavdata").decode("ascii")

    r_lan = client.post(
        "/api/local/transcribe",
        json={"audio_base64": audio_b64},
        headers={"X-Forwarded-For": "192.168.1.90"},
    )
    assert r_lan.status_code == 403

    class _FakeWhisperReg:
        @staticmethod
        def is_spec_available(spec: str) -> bool:
            return spec.startswith("local/mlx-whisper/")

        @staticmethod
        def transcribe_audio(
            audio_path: Path,
            glossary_terms: list[str] | None = None,
            *,
            model_id: str = "",
        ) -> str:
            assert audio_path.is_file()
            return "El teorema de Stokes generaliza Green"

    with patch("studio_worker.entrypoints.api.get_local_registry", return_value=_FakeWhisperReg()):
        r_ok = client.post(
            "/api/local/transcribe",
            json={"audio_base64": audio_b64, "glossary_terms": ["Stokes"]},
        )
    assert r_ok.status_code == 200
    assert router.cloud_called is False
    assert r_ok.json()["text"] == "El teorema de Stokes generaliza Green"


def test_kandly_snip_format_helper() -> None:
    snip_path = Path(__file__).resolve().parent.parent / "scripts" / "kandly-snip"
    loader = importlib.machinery.SourceFileLoader("kandly_snip_mod", str(snip_path))  # type: ignore[attr-defined]
    spec = importlib.util.spec_from_loader("kandly_snip_mod", loader)
    assert spec is not None and spec.loader is not None
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)

    assert mod._format_latex("x^2 + y^2", "raw") == "x^2 + y^2"
    assert mod._format_latex("x^2 + y^2", "inline") == "$x^2 + y^2$"
    assert mod._format_latex("x^2 + y^2", "display") == "$$\nx^2 + y^2\n$$"
    assert mod._format_latex("x^2 + y^2", "equation") == "\\begin{equation}\nx^2 + y^2\n\\end{equation}"
