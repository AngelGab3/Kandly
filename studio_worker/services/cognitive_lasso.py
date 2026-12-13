"""Cognitive Lasso services connecting handwritten notebook selections to Socratic Tutor, TikZ/Matplotlib, and FSRS."""

from __future__ import annotations

import base64
import contextlib
import tempfile
import uuid
from pathlib import Path
from typing import Any

from studio_worker.adapters.graphic_compiler import compile_with_visual_healing
from studio_worker.adapters.llm_router import LlmPort
from studio_worker.adapters.obsidian_pdf_materializer import (
    materialize_notebook,
    notebook_vault_dir,
)
from studio_worker.adapters.vault_sqlite import VaultRepository
from studio_worker.config import AppConfig
from studio_worker.domain.fsrs import create_initial_fsrs_state
from studio_worker.domain.notebook_models import (
    AnchorBBox,
    LassoAuditResponse,
    LassoDistillResponse,
    LassoGraphicResponse,
    PageAnchorMarkerDto,
)


def lasso_audit_proof(
    image_base64: str,
    router: LlmPort,
    latex_hint: str = "",
    language: str = "es",
) -> LassoAuditResponse:
    """Inspect a handwritten proof crop for missing hypotheses, sign errors, or boundary conditions."""
    img_bytes = base64.b64decode(image_base64)
    lang_label = "Spanish" if language == "es" else "English"
    system_prompt = (
        f"You are a rigorous Socratic tutor in physics, mathematics, and computer science responding in {lang_label}. "
        "Inspect the handwritten derivation crop carefully for missing hypotheses, sign or algebraic errors, "
        "omitted boundary/domain conditions, or hidden assumptions. Keep the marginal note concise and non-intrusive. "
        'Return ONLY valid JSON: {"verdict": "sound|needs_hypothesis|sign_or_algebra_error|boundary_missing", '
        '"marginal_note": "...", "socratic_question": "...", "missing_hypotheses": ["..."]}'
    )
    hint_line = f" Recognized LaTeX context: {latex_hint}" if latex_hint.strip() else ""
    user_prompt = f"Audit this handwritten derivation crop and produce a concise Socratic marginal note.{hint_line}"

    with tempfile.NamedTemporaryFile(suffix=".png", delete=True) as tmp:
        tmp.write(img_bytes)
        tmp.flush()
        raw = router.inspect_image_json("vision_realtime", Path(tmp.name), system_prompt, user_prompt)

    verdict = str(raw.get("verdict", "needs_hypothesis"))
    if verdict not in ("sound", "needs_hypothesis", "sign_or_algebra_error", "boundary_missing"):
        verdict = "needs_hypothesis"

    return LassoAuditResponse(
        verdict=verdict,  # type: ignore[arg-type]
        marginal_note=str(raw.get("marginal_note") or raw.get("feedback") or "Revisa las hipótesis del paso."),
        socratic_question=str(raw.get("socratic_question") or "¿Se cumplen todas las condiciones de frontera aquí?"),
        missing_hypotheses=[str(x) for x in (raw.get("missing_hypotheses") or [])],
    )


def lasso_embed_graphic(
    notebook_id: str,
    page_id: str,
    prompt_or_latex: str,
    engine: str,
    theme_mode: str,
    language: str,
    cfg: AppConfig,
    router: LlmPort,
    vault: VaultRepository,
) -> LassoGraphicResponse:
    """Generate and visually audit a TikZ or Matplotlib SVG diagram directly from a lasso equation/prompt."""
    resolved_engine = "matplotlib" if engine == "matplotlib" else "tikz"
    system_prompt = (
        f"You author publication-grade editorial {'Matplotlib Python (using lab_style.py)' if resolved_engine == 'matplotlib' else 'LaTeX TikZ standalone (using study_graphics.sty)'} "
        f"diagrams for STEM notebooks. Palette: cream #FBF8F1 / dark ink #1A1816 / orange #E65C00 / navy #1B365D. "
        f"Labels in {'Spanish' if language == 'es' else 'English'}. "
        'Return ONLY strict JSON: {"code": "..."}'
    )
    user_prompt = (
        f"Generate clean, self-contained {resolved_engine} code illustrating: {prompt_or_latex}. "
        f"Theme mode: {theme_mode}."
    )
    gen = router.complete_json("pedagogical_architect", system_prompt, user_prompt)
    code = str(gen.get("code") or "").strip()
    if not code:
        raise ValueError("Model returned empty graphic source code")

    doc = vault.get_studio_notebook(notebook_id)
    if doc is not None:
        nb_dir = notebook_vault_dir(vault.vault_dir, doc["subject_area"], doc["title"])
        out_dir = nb_dir / "assets" / "graphics"
    else:
        out_dir = cfg.paths.vault_dir / "graphics" / "notebook_embeds"
    out_dir.mkdir(parents=True, exist_ok=True)
    stem = f"lasso_{page_id[:8]}_{uuid.uuid4().hex[:6]}"

    res = compile_with_visual_healing(
        engine=resolved_engine,
        initial_code=code,
        output_dir=out_dir,
        stem=stem,
        cfg=cfg,
        router=router,
    )
    svg_content = ""
    if res.svg_path and res.svg_path.exists():
        svg_content = res.svg_path.read_text(encoding="utf-8")

    final_source = (
        res.source_path.read_text(encoding="utf-8")
        if (res.source_path and res.source_path.exists())
        else code
    )
    return LassoGraphicResponse(
        ok=res.success and bool(svg_content),
        engine=resolved_engine,  # type: ignore[arg-type]
        svg_content=svg_content,
        asset_url=f"/notebooks/{notebook_id}/assets/graphics/{stem}.svg",
        source_code=final_source,
        audit_approved=res.audit_approved,
        error=res.error_message,
    )


def lasso_distill_cards(
    notebook_id: str,
    page_id: str,
    page_index: int,
    anchor_bbox: AnchorBBox,
    image_base64: str,
    latex_hint: str,
    subject_area: str,
    language: str,
    router: LlmPort,
    vault: VaultRepository,
) -> LassoDistillResponse:
    """Distill a lasso region into a structural concept + anchored FSRS cards linked to (notebook_id, page_id, bbox)."""
    img_bytes = base64.b64decode(image_base64)
    lang_label = "academic Spanish" if language == "es" else "academic English"
    system_prompt = (
        f"You are Kandly's pedagogical architect for {subject_area}. "
        f"Distill 1 high-value structural concept and 1-2 active cards in {lang_label} "
        "(archetypes: oral_synthesis, hypothesis_breaker, visual_prediction, semantic_bridge). "
        "Titles MUST be strictly disciplinary (never meta-labels). "
        'Return ONLY valid JSON: {"concept_title":"...","summary_latex":"...","importance_score":0.85,'
        '"cards":[{"title":"...","archetype":"oral_synthesis","prompt_latex":"...","formal_synthesis_latex":"...",'
        '"glossary_terms":["..."],"atomic_rubric":{"propositions":[{"id":"p1","statement":"...","required":true,"weight":0.5}],'
        '"common_misconception":"..."}}]}'
    )
    hint_text = f" Recognized LaTeX: {latex_hint}" if latex_hint.strip() else ""
    user_prompt = f"Extract the core concept and author anchored FSRS card(s) from this handwritten lasso selection.{hint_text}"

    with tempfile.NamedTemporaryFile(suffix=".png", delete=True) as tmp:
        tmp.write(img_bytes)
        tmp.flush()
        raw = router.inspect_image_json("pedagogical_architect", Path(tmp.name), system_prompt, user_prompt)

    concept_title = str(raw.get("concept_title") or "Concepto Anclado").strip()
    summary_latex = str(raw.get("summary_latex") or latex_hint or concept_title).strip()
    importance = float(raw.get("importance_score", 0.8))

    embedding: list[float] = []
    try:
        vecs = router.embed_texts([f"{concept_title}\n{summary_latex}"])
        if vecs and vecs[0]:
            embedding = [float(x) for x in vecs[0]]
    except Exception:
        embedding = []

    bbox_dict = anchor_bbox.model_dump()
    concept_id = vault.insert_concept(
        notebook_id=notebook_id,
        page_id=page_id,
        title=concept_title,
        subject_area=subject_area,
        language=language,
        summary_latex=summary_latex,
        importance_score=importance,
        embedding=embedding,
        anchor_bbox=bbox_dict,
    )

    raw_cards: list[dict[str, Any]] = list(raw.get("cards") or [])
    if not raw_cards:
        raw_cards = [
            {
                "title": concept_title,
                "archetype": "oral_synthesis",
                "prompt_latex": f"Explica el significado estructural y condiciones de {concept_title}.",
                "formal_synthesis_latex": summary_latex,
                "glossary_terms": [concept_title],
                "atomic_rubric": {
                    "propositions": [
                        {
                            "id": "p1",
                            "statement": f"Enuncia correctamente {concept_title}",
                            "required": True,
                            "weight": 1.0,
                        }
                    ],
                    "common_misconception": "",
                },
            }
        ]

    created_ids: list[str] = []
    for rc in raw_cards:
        archetype = str(rc.get("archetype", "oral_synthesis"))
        if archetype not in ("oral_synthesis", "hypothesis_breaker", "visual_prediction", "semantic_bridge"):
            archetype = "oral_synthesis"
        card_payload: dict[str, Any] = {
            "concept_id": concept_id,
            "archetype": archetype,
            "language": language,
            "title": str(rc.get("title") or concept_title).strip(),
            "prompt_latex": str(rc.get("prompt_latex") or concept_title).strip(),
            "formal_synthesis_latex": str(rc.get("formal_synthesis_latex") or summary_latex).strip(),
            "atomic_rubric": rc.get("atomic_rubric")
            or {"propositions": [], "common_misconception": ""},
            "glossary_terms": [str(g) for g in (rc.get("glossary_terms") or [])],
            "status": "active",
            "anchor_page_id": page_id,
            "anchor_bbox_json": bbox_dict,
        }
        cid = vault.insert_card(card_payload, create_initial_fsrs_state())
        vault.write_card_markdown({**card_payload, "id": cid})
        created_ids.append(cid)

    # Re-materialize notebook & concept Obsidian backlinks
    with contextlib.suppress(Exception):
        materialize_notebook(vault, notebook_id, generate_pdf=False)

    all_anchors = [
        PageAnchorMarkerDto(**a)
        for a in vault.list_notebook_anchors(notebook_id)
        if str(a["card_id"]) in created_ids
    ]
    return LassoDistillResponse(
        concept_id=concept_id,
        concept_title=concept_title,
        card_ids=created_ids,
        anchors=all_anchors,
    )
