"""Unit tests for the headless Antigravity CLI (`agy`) provider (mocked subprocess)."""

from __future__ import annotations

import json
import subprocess
from pathlib import Path
from typing import Any
from unittest.mock import patch

import pytest
from studio_worker.adapters.agy_cli import (
    is_agy_available,
    parse_agy_model,
    run_agy_prompt,
)
from studio_worker.adapters.llm_router import ModelRouter
from studio_worker.config import load_models_config


def test_parse_agy_model() -> None:
    assert parse_agy_model("agy/gemini-helium-medium") == "gemini-helium-medium"
    assert parse_agy_model("agy/gemini-helium-high") == "gemini-helium-high"
    with pytest.raises(ValueError):
        parse_agy_model("gemini/gemini-2.5-flash")
    with pytest.raises(ValueError):
        parse_agy_model("agy/")


def test_disable_agy_env_flag(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("KANDLY_DISABLE_AGY", "1")
    assert is_agy_available() is False
    cfg = load_models_config()
    router = ModelRouter(models_cfg=cfg)
    assert router.is_spec_ready(router.get_role("socratic_evaluator").primary) is False


def test_all_models_yaml_roles_ready_with_agy_and_no_api_keys(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    for var in ("GEMINI_API_KEY", "ANTHROPIC_API_KEY", "GROQ_API_KEY", "NVIDIA_API_KEY", "OPENAI_API_KEY"):
        monkeypatch.delenv(var, raising=False)
    monkeypatch.delenv("KANDLY_DISABLE_AGY", raising=False)

    with patch("studio_worker.adapters.agy_cli.resolve_agy_bin", return_value="/opt/homebrew/bin/agy"):
        router = ModelRouter(models_cfg=load_models_config())
        assert router.get_role("socratic_evaluator").primary.model == "agy/gemini-helium-medium"
        assert router.get_role("pedagogical_architect").primary.model == "agy/gemini-helium-high"
        assert router.get_role("vision_ingestor").primary.model == "agy/gemini-helium-high"
        assert router.get_role("vision_realtime").primary.model == "agy/gemini-helium-low"
        assert router.get_role("visual_critic").primary.model == "agy/gemini-helium-low"
        math_fb = router.get_role("math_ocr").fallback
        assert math_fb is not None
        assert math_fb.model == "agy/gemini-helium-low"
        for role_name in (
            "vision_ingestor",
            "vision_realtime",
            "pedagogical_architect",
            "visual_critic",
            "socratic_evaluator",
            "math_ocr",
            "speech_to_text",
            "embeddings",
        ):
            assert router.has_ready_model(role_name) is True, f"Role {role_name} should be READY"


def test_router_complete_json_dispatches_to_agy_and_repairs_latex() -> None:
    captured_cmd: list[str] = []

    def _fake_run(cmd: list[str], **kwargs: Any) -> subprocess.CompletedProcess[str]:
        captured_cmd.extend(cmd)
        envelope = {
            "conversation_id": "conv-1",
            "status": "SUCCESS",
            "response": '{"latex": "\\nabla \\cdot E = \\rho", "ok": true}',
        }
        return subprocess.CompletedProcess(cmd, 0, stdout=json.dumps(envelope), stderr="")

    with (
        patch("studio_worker.adapters.agy_cli.resolve_agy_bin", return_value="/opt/homebrew/bin/agy"),
        patch("studio_worker.adapters.agy_cli.subprocess.run", side_effect=_fake_run),
    ):
        router = ModelRouter(models_cfg=load_models_config())
        res = router.complete_json("socratic_evaluator", "Be rigorous.", "Check Gauss law.")

    assert res["ok"] is True
    assert r"\nabla" in res["latex"]
    assert "--model" in captured_cmd
    assert captured_cmd[captured_cmd.index("--model") + 1] == "gemini-helium-medium"
    assert "--output-format" in captured_cmd
    assert "--no-server" in captured_cmd
    assert "--disable-slash-commands" in captured_cmd


def test_router_inspect_image_json_stages_image_and_passes_add_dir(tmp_path: Path) -> None:
    img = tmp_path / "eq.png"
    img.write_bytes(b"\x89PNG\r\n\x1a\nfake")
    captured: dict[str, Any] = {}

    def _fake_run(cmd: list[str], **kwargs: Any) -> subprocess.CompletedProcess[str]:
        captured["cmd"] = cmd
        captured["cwd"] = kwargs.get("cwd")
        add_dir = cmd[cmd.index("--add-dir") + 1]
        captured["staged_exists"] = (Path(add_dir) / "input.png").is_file()
        envelope = {"status": "SUCCESS", "response": '{"latex": "E = mc^2", "confidence": 0.98}'}
        return subprocess.CompletedProcess(cmd, 0, stdout=json.dumps(envelope), stderr="")

    with (
        patch("studio_worker.adapters.agy_cli.resolve_agy_bin", return_value="/opt/homebrew/bin/agy"),
        patch("studio_worker.adapters.agy_cli.subprocess.run", side_effect=_fake_run),
    ):
        router = ModelRouter(models_cfg=load_models_config())
        res = router.inspect_image_json("vision_ingestor", img, "OCR", "Read equation")

    assert captured["staged_exists"] is True
    assert res == {"latex": "E = mc^2", "confidence": 0.98}
    assert captured["cmd"][captured["cmd"].index("--model") + 1] == "gemini-helium-high"


def test_run_agy_prompt_raises_on_nonzero_exit_and_failed_status() -> None:
    err_proc = subprocess.CompletedProcess(["agy"], 1, stdout="", stderr="boom")
    with (
        patch("studio_worker.adapters.agy_cli.resolve_agy_bin", return_value="/opt/homebrew/bin/agy"),
        patch("studio_worker.adapters.agy_cli.subprocess.run", return_value=err_proc),
        pytest.raises(RuntimeError, match="exited with code 1"),
    ):
        run_agy_prompt("gemini-helium-low", "", "hi")

    bad_status = subprocess.CompletedProcess(
        ["agy"], 0, stdout=json.dumps({"status": "ERROR", "error": "quota"}), stderr=""
    )
    with (
        patch("studio_worker.adapters.agy_cli.resolve_agy_bin", return_value="/opt/homebrew/bin/agy"),
        patch("studio_worker.adapters.agy_cli.subprocess.run", return_value=bad_status),
        pytest.raises(RuntimeError, match="status=ERROR"),
    ):
        run_agy_prompt("gemini-helium-low", "", "hi")
