"""Pydantic v2 models for Kandly Studio US Letter notebooks, delta ops, cognitive lasso & Git Time Machine."""

from __future__ import annotations

from typing import Any, Literal

from pydantic import BaseModel, Field

LETTER_PORTRAIT_WIDTH = 816.0
LETTER_PORTRAIT_HEIGHT = 1056.0
LETTER_LANDSCAPE_WIDTH = 1056.0
LETTER_LANDSCAPE_HEIGHT = 816.0

PaperTemplate = Literal[
    "blank",
    "grid_fine",
    "grid_medium",
    "dot_grid",
    "ruled",
    "cornell",
    "axes",
]
PageOrientation = Literal["portrait", "landscape"]
InkToolKind = Literal[
    "fountain_pen",
    "technical_pen",
    "brush",
    "highlighter",
    "auto_shape",
]
CanvasObjectType = Literal[
    "text",
    "latex",
    "image",
    "svg_graphic",
    "audio_track",
    "socratic_note",
]
NotebookOpType = Literal[
    "add_stroke",
    "delete_stroke",
    "update_stroke",
    "replace_strokes",
    "upsert_object",
    "delete_object",
    "page_meta",
    "page_insert",
    "page_delete",
    "page_reorder",
    "audio_attach",
]


class AnchorBBox(BaseModel):
    x: float = Field(ge=0.0)
    y: float = Field(ge=0.0)
    width: float = Field(gt=0.0)
    height: float = Field(gt=0.0)


class KandlyPoint(BaseModel):
    x: float
    y: float
    p: float = 1.0
    tilt: float = 0.0
    t: int = 0
    audio_ms: int | None = None


class KandlyStroke(BaseModel):
    id: str
    tool: InkToolKind = "fountain_pen"
    color: int = 0xFF1A1816
    base_width: float = 2.6
    opacity: float = 1.0
    is_straight_line: bool = False
    group_id: str | None = None
    audio_start_ms: int | None = None
    points: list[KandlyPoint] = Field(default_factory=list)


class CanvasObjectDto(BaseModel):
    id: str
    page_id: str
    object_type: CanvasObjectType
    x: float
    y: float
    width: float
    height: float
    rotation: float = 0.0
    z_index: int = 0
    data: dict[str, Any] = Field(default_factory=dict)


class NotebookPageDto(BaseModel):
    id: str
    notebook_id: str
    page_index: int
    orientation: PageOrientation = "portrait"
    template: PaperTemplate = "dot_grid"
    is_bookmarked: bool = False
    pdf_asset_path: str | None = None
    pdf_page_index: int | None = None
    page_width: float = LETTER_PORTRAIT_WIDTH
    page_height: float = LETTER_PORTRAIT_HEIGHT
    audio_asset_path: str | None = None
    audio_duration_ms: int = 0
    ocr_markdown: str = ""
    strokes: list[KandlyStroke] = Field(default_factory=list)
    objects: list[CanvasObjectDto] = Field(default_factory=list)
    updated_at: str = ""


class NotebookSummaryDto(BaseModel):
    id: str
    title: str
    subject_area: str
    language: str = "es"
    source_type: str = "kandly_native"
    source_path: str = ""
    folder_name: str = ""
    cover_color: str = "#E65C00"
    default_template: PaperTemplate = "dot_grid"
    page_count: int = 0
    updated_at: str = ""


class NotebookDocumentDto(NotebookSummaryDto):
    pages: list[NotebookPageDto] = Field(default_factory=list)
    latest_op_seq: int = 0


class NotebooksListResponse(BaseModel):
    notebooks: list[NotebookSummaryDto] = Field(default_factory=list)


class CreateNotebookRequest(BaseModel):
    notebook_id: str | None = None
    initial_page_ids: list[str] | None = None
    title: str = Field(min_length=1, max_length=200)
    subject_area: Literal["physics", "mathematics", "computer_science", "interdisciplinary"] = "mathematics"
    language: Literal["es", "en"] = "es"
    folder_name: str = ""
    cover_color: str = "#E65C00"
    default_template: PaperTemplate = "dot_grid"
    initial_pages: int = Field(default=1, ge=1, le=50)
    orientation: PageOrientation = "portrait"


class NotebookOpItem(BaseModel):
    client_op_id: str = Field(min_length=1)
    page_id: str | None = None
    op_type: NotebookOpType
    payload: dict[str, Any] = Field(default_factory=dict)
    created_at: str | None = None


class PushNotebookOpsRequest(BaseModel):
    ops: list[NotebookOpItem] = Field(default_factory=list)
    auto_materialize: bool = True
    create_snapshot: bool = False
    snapshot_message: str | None = None


class PushNotebookOpsResponse(BaseModel):
    ok: bool = True
    notebook_id: str
    applied_count: int
    skipped_duplicates: int
    latest_op_seq: int
    materialized_pdf: str | None = None
    snapshot_commit: str | None = None


class PullNotebookOpsResponse(BaseModel):
    notebook_id: str
    latest_op_seq: int
    ops: list[dict[str, Any]] = Field(default_factory=list)


class ImportCnoteRequest(BaseModel):
    cnote_path: str | None = None
    cnote_base64: str | None = None
    filename: str = "imported.cnote"
    title: str | None = None
    subject_area: Literal["physics", "mathematics", "computer_science", "interdisciplinary"] | None = None
    language: Literal["es", "en"] | None = None


class ImportPdfRequest(BaseModel):
    pdf_path: str | None = None
    pdf_base64: str | None = None
    filename: str = "document.pdf"
    title: str | None = None
    subject_area: Literal["physics", "mathematics", "computer_science", "interdisciplinary"] = "mathematics"
    language: Literal["es", "en"] = "es"
    target_notebook_id: str | None = None
    insert_after_page_index: int | None = None


class PageAnchorMarkerDto(BaseModel):
    card_id: str
    concept_id: str
    notebook_id: str
    page_id: str
    page_index: int
    title: str
    archetype: str
    anchor_bbox: AnchorBBox | None = None
    stability: float | None = None
    difficulty: float | None = None
    retrievability: float = 0.0
    reps: int = 0
    has_hypercorrection: bool = False
    due: str = ""


class NotebookAnchorsResponse(BaseModel):
    notebook_id: str
    anchors: list[PageAnchorMarkerDto] = Field(default_factory=list)


class LassoAuditRequest(BaseModel):
    notebook_id: str
    page_id: str
    anchor_bbox: AnchorBBox
    image_base64: str = Field(min_length=1)
    mime_type: str = "image/png"
    latex_hint: str = ""
    language: Literal["es", "en"] = "es"


class LassoAuditResponse(BaseModel):
    verdict: Literal["sound", "needs_hypothesis", "sign_or_algebra_error", "boundary_missing"]
    marginal_note: str
    socratic_question: str
    missing_hypotheses: list[str] = Field(default_factory=list)


class LassoGraphicRequest(BaseModel):
    notebook_id: str
    page_id: str
    prompt_or_latex: str = Field(min_length=1)
    engine: Literal["tikz", "matplotlib"] = "tikz"
    theme_mode: Literal["paper", "ink"] = "paper"
    language: Literal["es", "en"] = "es"


class LassoGraphicResponse(BaseModel):
    ok: bool
    engine: Literal["tikz", "matplotlib"]
    svg_content: str
    asset_url: str
    source_code: str
    audit_approved: bool = True
    error: str | None = None


class LassoDistillRequest(BaseModel):
    notebook_id: str
    page_id: str
    page_index: int = Field(default=0, ge=0)
    anchor_bbox: AnchorBBox
    image_base64: str = Field(min_length=1)
    mime_type: str = "image/png"
    latex_hint: str = ""
    subject_area: Literal["physics", "mathematics", "computer_science", "interdisciplinary"] = "mathematics"
    language: Literal["es", "en"] = "es"


class LassoDistillResponse(BaseModel):
    concept_id: str
    concept_title: str
    card_ids: list[str] = Field(default_factory=list)
    anchors: list[PageAnchorMarkerDto] = Field(default_factory=list)


class NotebookSearchHitDto(BaseModel):
    notebook_id: str
    notebook_title: str
    subject_area: str
    page_id: str
    page_index: int
    snippet: str
    anchor_bbox: AnchorBBox | None = None
    score: float


class NotebookSearchResponse(BaseModel):
    query: str
    hits: list[NotebookSearchHitDto] = Field(default_factory=list)


class VaultCommitDto(BaseModel):
    commit_hash: str
    short_hash: str
    timestamp: str
    message: str
    files_changed: list[str] = Field(default_factory=list)


class VaultHistoryResponse(BaseModel):
    repo_initialized: bool = True
    commits: list[VaultCommitDto] = Field(default_factory=list)


class VaultSnapshotRequest(BaseModel):
    message: str = "Manual Studio snapshot"


class VaultRestoreRequest(BaseModel):
    commit_hash: str = Field(min_length=4)
    notebook_id: str
    page_index: int | None = None


class VaultRestoreResponse(BaseModel):
    ok: bool = True
    backup_commit: str | None = None
    restored_commit: str
    notebook_id: str
    page_index: int | None = None
    restored_files: list[str] = Field(default_factory=list)
