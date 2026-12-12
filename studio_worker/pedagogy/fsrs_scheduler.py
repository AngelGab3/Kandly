"""FSRS v5/v6 spaced-repetition scheduler wrapper using py-fsrs."""

from __future__ import annotations

from datetime import datetime, timezone
from typing import Any

import fsrs


def create_initial_fsrs_state() -> dict[str, Any]:
    """Create a fresh FSRS Card state due immediately for its first review."""
    card = fsrs.Card()
    d = card.to_dict()
    return {
        "state_dict": d,
        "due": d["due"],
        "stability": d.get("stability"),
        "difficulty": d.get("difficulty"),
        "reps": 0,
        "lapses": 0,
        "last_review": d.get("last_review"),
    }


def apply_fsrs_review(
    current_fsrs: dict[str, Any],
    rating: int,
    desired_retention: float = 0.90,
) -> dict[str, Any]:
    """Advance an FSRS card state given a rating in {1: Again, 2: Hard, 3: Good, 4: Easy}."""
    if rating not in (1, 2, 3, 4):
        raise ValueError(f"Invalid FSRS rating {rating}; expected 1..4")

    scheduler = fsrs.Scheduler(desired_retention=desired_retention)
    card = fsrs.Card.from_dict(current_fsrs["state_dict"])
    updated_card, _review_log = scheduler.review_card(
        card,
        fsrs.Rating(rating),
        review_datetime=datetime.now(timezone.utc),
    )
    d = updated_card.to_dict()
    prev_reps = int(current_fsrs.get("reps", 0))
    prev_lapses = int(current_fsrs.get("lapses", 0))
    return {
        "state_dict": d,
        "due": d["due"],
        "stability": d.get("stability"),
        "difficulty": d.get("difficulty"),
        "reps": prev_reps + 1,
        "lapses": prev_lapses + (1 if rating == 1 else 0),
        "last_review": d.get("last_review"),
    }
