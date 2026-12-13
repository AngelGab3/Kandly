"""Shared HTTP API contracts (Pydantic v2) powering FastAPI OpenAPI 3.1."""

from __future__ import annotations

from typing import Literal

from pydantic import BaseModel, Field, model_validator

from studio_worker.domain.entities import (
    AtomicRubric,
    PropositionStatus,
    SubjectMasteryStat,
)


class HealthResponse(BaseModel):
    ok: bool = True
    mode: str = "local_vault"
    cards_count: int
    due_count: int = 0


class CardDto(BaseModel):
    id: str
    concept_id: str
    bridge_concept_id: str | None = None
    archetype: str
    language: str
    title: str
    prompt_latex: str
    formal_synthesis_latex: str
    atomic_rubric: AtomicRubric
    glossary_terms: list[str] = Field(default_factory=list)
    front_svg_path: str | None = None
    front_png_path: str | None = None
    back_svg_path: str | None = None
    back_png_path: str | None = None
    front_svg_url: str | None = None
    back_svg_url: str | None = None
    front_png_url: str | None = None
    back_png_url: str | None = None
    graphic_engine: str | None = None
    status: str = "active"
    scheduled_release_date: str
    created_at: str
    due: str
    stability: float | None = None
    difficulty: float | None = None
    reps: int = 0
    lapses: int = 0
    concept_title: str | None = None
    notebook_title: str | None = None
    subject_area: str | None = None
    notebook_id: str | None = None
    page_id: str | None = None
    page_index: int | None = None
    anchor_bbox_json: dict[str, float] | None = None


class CardsListResponse(BaseModel):
    cards: list[CardDto]


class HomeMetricsResponse(BaseModel):
    due_count: int
    active_total: int
    backlog_count: int
    released_today_count: int
    streak_days: int
    calibration_accuracy_c3: float | None = None
    calibration_c3_total: int = 0
    pending_hypercorrections: int
    next_due_card: CardDto | None = None
    subject_breakdown: list[SubjectMasteryStat] = Field(default_factory=list)
    calibration_matrix: dict[str, dict[str, int]] = Field(default_factory=dict)


class EvaluateRequest(BaseModel):
    action: Literal["evaluate", "override_rating"] = "evaluate"
    card_id: str = Field(min_length=1)
    confidence_level: Literal[1, 2, 3] | None = None
    attempt_count: Literal[1, 2] = 1
    student_text: str = ""
    scratchpad_latex: str = ""
    audio_base64: str | None = None
    audio_mime_type: str = "audio/webm"
    prior_socratic_question: str | None = None
    override_rating: Literal[1, 2, 3, 4] | None = None
    review_log_id: str | None = None

    @model_validator(mode="after")
    def _validate_mode(self) -> EvaluateRequest:
        if self.action == "override_rating":
            if self.override_rating is None:
                raise ValueError("override_rating is required when action is 'override_rating'")
            return self
        if self.confidence_level is None:
            raise ValueError("confidence_level (1..3) is required for evaluate action")
        has_input = bool(
            self.student_text.strip()
            or self.scratchpad_latex.strip()
            or (self.audio_base64 and self.audio_base64.strip())
        )
        if not has_input:
            raise ValueError("Provide student_text, scratchpad_latex, or audio_base64")
        return self


class PropositionResultDto(BaseModel):
    id: str
    status: PropositionStatus
    note: str = ""


class EvaluateResponse(BaseModel):
    status: Literal["socratic_followup", "completed"]
    proposition_results: list[PropositionResultDto] = Field(default_factory=list)
    detected_errors: list[str] = Field(default_factory=list)
    feedback: str = ""
    socratic_question: str | None = None
    suggested_rating: Literal[1, 2, 3, 4]
    final_rating: Literal[1, 2, 3, 4] | None = None
    transcript_text: str = ""
    hypercorrection_triggered: bool = False
    formal_synthesis_latex: str | None = None
    back_svg_path: str | None = None
    next_due: str | None = None
    review_log_id: str | None = None
    stability: float | None = None
    difficulty: float | None = None
    reps: int | None = None
    lapses: int | None = None


class OverrideRatingRequest(BaseModel):
    rating: Literal[1, 2, 3, 4]
    review_log_id: str | None = None


class OverrideRatingResponse(BaseModel):
    ok: bool = True
    card_id: str
    review_log_id: str | None = None
    rating: Literal[1, 2, 3, 4]
    hypercorrection_triggered: bool = False
    next_due: str
    stability: float | None = None
    difficulty: float | None = None
    reps: int
    lapses: int


class PencilToLatexRequest(BaseModel):
    image_base64: str = Field(min_length=1)
    mime_type: str = "image/png"
    context_hint: str = ""
    card_id: str | None = None


class PencilToLatexResponse(BaseModel):
    latex: str
    display_latex: str
    confidence: float
