"""Pure deterministic FSRS v5/v6 scheduler rules (zero side effects or I/O)."""

from __future__ import annotations

from copy import deepcopy
from datetime import UTC, datetime
from typing import Any, TypedDict, cast

import fsrs

SECONDS_PER_DAY = 86_400


class FsrsStateSnapshot(TypedDict):
    state_dict: dict[str, Any]
    state: int
    step: int | None
    due: str
    stability: float | None
    difficulty: float | None
    elapsed_days: int
    scheduled_days: int
    reps: int
    lapses: int
    last_review: str | None


def create_initial_fsrs_state(now: datetime | None = None) -> dict[str, Any]:
    """Create a fresh FSRS Card state due immediately for its first review."""
    due_dt = (now or datetime.now(UTC)).astimezone(UTC)
    card = fsrs.Card(due=due_dt)
    d: dict[str, Any] = dict(cast(dict[str, Any], card.to_dict()))
    return {
        "state_dict": d,
        "state": int(d["state"]),
        "step": d.get("step"),
        "due": str(d["due"]),
        "stability": d.get("stability"),
        "difficulty": d.get("difficulty"),
        "elapsed_days": 0,
        "scheduled_days": 0,
        "reps": 0,
        "lapses": 0,
        "last_review": d.get("last_review"),
    }


def _normalize_state_dict(raw: dict[str, Any]) -> dict[str, Any]:
    normalized = deepcopy(raw)
    if "card_id" not in normalized or normalized["card_id"] is None:
        normalized["card_id"] = 0
    return normalized


def apply_fsrs_review(
    current_fsrs: dict[str, Any],
    rating: int,
    desired_retention: float = 0.90,
    review_datetime: datetime | None = None,
) -> dict[str, Any]:
    """Advance an FSRS card state deterministically given a rating in {1..4}."""
    if rating not in (1, 2, 3, 4):
        raise ValueError(f"Invalid FSRS rating {rating}; expected 1..4")

    review_dt = (review_datetime or datetime.now(UTC)).astimezone(UTC)
    scheduler = fsrs.Scheduler(
        desired_retention=desired_retention,
        enable_fuzzing=False,
    )
    state_dict = _normalize_state_dict(dict(current_fsrs["state_dict"]))
    card = fsrs.Card.from_dict(cast(Any, state_dict))
    prev_state = int(card.state.value)
    prev_last_review = card.last_review
    elapsed_days = (
        max(0, (review_dt - prev_last_review).days) if prev_last_review else 0
    )

    updated_card, _review_log = scheduler.review_card(
        card,
        fsrs.Rating(rating),
        review_datetime=review_dt,
    )
    d: dict[str, Any] = dict(cast(dict[str, Any], updated_card.to_dict()))
    next_state = int(d["state"])
    due_dt = updated_card.due
    scheduled_days = (
        max(1, round((due_dt - review_dt).total_seconds() / SECONDS_PER_DAY))
        if next_state == fsrs.State.Review.value
        else 0
    )
    prev_reps = int(current_fsrs.get("reps", 0))
    prev_lapses = int(current_fsrs.get("lapses", 0))
    is_lapse = prev_state == fsrs.State.Review.value and rating == 1

    return {
        "state_dict": d,
        "state": next_state,
        "step": d.get("step"),
        "due": str(d["due"]),
        "stability": d.get("stability"),
        "difficulty": d.get("difficulty"),
        "elapsed_days": elapsed_days,
        "scheduled_days": scheduled_days,
        "reps": prev_reps + 1,
        "lapses": prev_lapses + (1 if is_lapse else 0),
        "last_review": d.get("last_review"),
    }
