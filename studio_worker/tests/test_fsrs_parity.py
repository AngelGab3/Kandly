"""FSRS deterministic parity tests against canonical shared JSON vectors."""

from __future__ import annotations

import json
from datetime import UTC, datetime
from pathlib import Path
from typing import Any

import pytest
from studio_worker.pedagogy.fsrs_scheduler import (
    apply_fsrs_review,
    create_initial_fsrs_state,
)

REPO_ROOT = Path(__file__).resolve().parents[2]
VECTORS_PATH = REPO_ROOT / "shared" / "fsrs_parity_vectors.json"


def _load_sequences() -> list[dict[str, Any]]:
    payload = json.loads(VECTORS_PATH.read_text(encoding="utf-8"))
    return list(payload["sequences"])


@pytest.mark.parametrize("seq", _load_sequences(), ids=lambda s: s["name"])
def test_fsrs_parity_sequences(seq: dict[str, Any]) -> None:
    initial_due = datetime.fromisoformat(seq["initial_due"].replace("Z", "+00:00")).astimezone(UTC)
    desired_retention = float(seq["desired_retention"])
    current = create_initial_fsrs_state(now=initial_due)

    for idx, step in enumerate(seq["steps"]):
        review_dt = datetime.fromisoformat(
            step["review_datetime"].replace("Z", "+00:00")
        ).astimezone(UTC)
        expected = step["expected"]

        current = apply_fsrs_review(
            current,
            rating=int(step["rating"]),
            desired_retention=desired_retention,
            review_datetime=review_dt,
        )

        assert current["state"] == expected["state"], f"{seq['name']} step {idx} state mismatch"
        assert current["step"] == expected["step"], f"{seq['name']} step {idx} step mismatch"
        assert current["reps"] == expected["reps"], f"{seq['name']} step {idx} reps mismatch"
        assert current["lapses"] == expected["lapses"], f"{seq['name']} step {idx} lapses mismatch"
        assert current["elapsed_days"] == expected["elapsed_days"]
        assert current["scheduled_days"] == expected["scheduled_days"]
        assert abs(float(current["stability"]) - float(expected["stability"])) <= 1e-6
        assert abs(float(current["difficulty"]) - float(expected["difficulty"])) <= 1e-6

        actual_due = datetime.fromisoformat(str(current["due"]).replace("Z", "+00:00"))
        expected_due = datetime.fromisoformat(str(expected["due"]).replace("Z", "+00:00"))
        assert abs((actual_due - expected_due).total_seconds()) == 0.0

        actual_last = datetime.fromisoformat(str(current["last_review"]).replace("Z", "+00:00"))
        expected_last = datetime.fromisoformat(str(expected["last_review"]).replace("Z", "+00:00"))
        assert abs((actual_last - expected_last).total_seconds()) == 0.0


def test_fsrs_accepts_ts_state_dict_without_card_id() -> None:
    ts_state = {
        "state_dict": {
            "state": 2,
            "step": None,
            "stability": 8.2956,
            "difficulty": 1.0,
            "due": "2026-12-20T12:00:00Z",
            "last_review": "2026-12-12T12:00:00Z",
        },
        "reps": 1,
        "lapses": 0,
    }
    res = apply_fsrs_review(
        ts_state,
        rating=3,
        desired_retention=0.90,
        review_datetime=datetime(2026, 12, 20, 12, 0, 0, tzinfo=UTC),
    )
    assert res["state"] == 2
    assert res["step"] is None
    assert res["reps"] == 2
    assert res["lapses"] == 0
