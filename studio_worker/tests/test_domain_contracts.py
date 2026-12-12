"""Unit tests for domain contracts and OpenAPI 3.1 schema consistency."""

from __future__ import annotations

import json
from pathlib import Path

import pytest
from pydantic import ValidationError
from studio_worker.config import load_app_config
from studio_worker.domain.contracts import EvaluateRequest, OverrideRatingRequest
from studio_worker.entrypoints.api import create_app


def test_evaluate_request_validation_rules() -> None:
    req = EvaluateRequest(card_id="abc", confidence_level=3, student_text="Unitary matrices preserve norms")
    assert req.attempt_count == 1
    assert req.action == "evaluate"

    with pytest.raises(ValidationError):
        EvaluateRequest(card_id="abc", confidence_level=2)

    with pytest.raises(ValidationError):
        EvaluateRequest(card_id="abc", action="override_rating")

    override_req = EvaluateRequest(card_id="abc", action="override_rating", override_rating=4)
    assert override_req.override_rating == 4


def test_override_rating_request_bounds() -> None:
    assert OverrideRatingRequest(rating=1).rating == 1
    assert OverrideRatingRequest(rating=4).rating == 4
    with pytest.raises(ValidationError):
        OverrideRatingRequest(rating=5)  # type: ignore[arg-type]


def test_committed_openapi_schema_matches_fastapi() -> None:
    cfg = load_app_config()
    spec_path = Path(cfg.repo_root) / "studio_worker" / "openapi.json"
    assert spec_path.exists(), "Run `python -m studio_worker.cli export-openapi` to generate openapi.json"
    committed = json.loads(spec_path.read_text(encoding="utf-8"))
    generated = create_app(cfg=cfg).openapi()
    assert committed["paths"] == generated["paths"]
    assert committed["components"]["schemas"] == generated["components"]["schemas"]
