"""Core Pydantic v2 domain entities for Kandly."""

from __future__ import annotations

from typing import Literal

from pydantic import BaseModel, Field

SubjectArea = Literal["physics", "mathematics", "computer_science", "interdisciplinary"]
LanguageCode = Literal["en", "es"]
Archetype = Literal[
    "oral_synthesis",
    "hypothesis_breaker",
    "visual_prediction",
    "semantic_bridge",
]
CardStatus = Literal["backlog", "active", "suspended", "archived"]
GraphicEngine = Literal["tikz", "matplotlib"]
PropositionStatus = Literal["covered", "partial", "missing"]
PipelineStage = Literal[
    "extract",
    "distill",
    "rubric",
    "graphic",
    "audit",
    "persist",
]


class Proposition(BaseModel):
    id: str
    statement: str
    required: bool = True
    weight: float = 0.34


class AtomicRubric(BaseModel):
    propositions: list[Proposition] = Field(default_factory=list)
    common_misconception: str = ""


class FsrsStateRecord(BaseModel):
    card_id: str
    state_dict: dict[str, object]
    state: int = 1
    step: int | None = 0
    due: str
    stability: float | None = None
    difficulty: float | None = None
    elapsed_days: int = 0
    scheduled_days: int = 0
    reps: int = 0
    lapses: int = 0
    last_review: str | None = None


class SubjectMasteryStat(BaseModel):
    subject_area: str
    total_cards: int
    due_cards: int
    avg_stability: float
