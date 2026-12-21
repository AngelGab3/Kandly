"""Cognitive Lasso services connecting handwritten notebook selections to Socratic Tutor, TikZ/Matplotlib, and FSRS."""

from __future__ import annotations

import base64
import contextlib
import tempfile
import threading
import uuid
from datetime import UTC, datetime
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
    GenerateFlashcardsNowResponse,
    GenerateStructuredDocResponse,
    LassoAuditResponse,
    LassoDistillResponse,
    LassoGraphicResponse,
    PageAnchorMarkerDto,
)
from studio_worker.services.local_engine import (
    distill_flashcards_locally,
    structure_notes_locally,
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
        theme_mode=theme_mode,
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

    raw: dict[str, Any] = {}
    if router.has_ready_model("pedagogical_architect"):
        try:
            with tempfile.NamedTemporaryFile(suffix=".png", delete=True) as tmp:
                tmp.write(img_bytes)
                tmp.flush()
                raw = router.inspect_image_json(
                    "pedagogical_architect", Path(tmp.name), system_prompt, user_prompt
                )
        except Exception:
            raw = {}

    if not raw:
        nb_doc = vault.get_studio_notebook(notebook_id)
        nb_title = str(nb_doc["title"]) if nb_doc is not None else "Apunte"
        snippet = latex_hint.strip()
        if not snippet and nb_doc is not None:
            for p in nb_doc.get("pages") or []:
                if str(p.get("id")) == page_id:
                    snippet = str(p.get("ocr_markdown") or p.get("structured_doc_markdown") or "").strip()
                    break
        raw = distill_flashcards_locally(
            title=nb_title,
            subject_area=subject_area,
            corpus=snippet or nb_title,
            language=language,
            max_cards=2,
            notebook_id=notebook_id,
        )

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


def _markdown_to_latex_document(title: str, markdown: str) -> str:
    body_lines: list[str] = []
    for raw in markdown.splitlines():
        line = raw.rstrip()
        if line.startswith("# "):
            body_lines.append(f"\\section*{{{line[2:].strip()}}}")
        elif line.startswith("## "):
            body_lines.append(f"\\subsection*{{{line[3:].strip()}}}")
        elif line.startswith("### "):
            body_lines.append(f"\\subsubsection*{{{line[4:].strip()}}}")
        elif line.startswith("> "):
            body_lines.append(f"\\begin{{quote}}\n{line[2:].strip()}\n\\end{{quote}}")
        else:
            body_lines.append(line)
    joined = "\n".join(body_lines)
    return (
        "\\documentclass[11pt,letterpaper]{article}\n"
        "\\usepackage[utf8]{inputenc}\n"
        "\\usepackage{amsmath,amssymb,amsthm}\n"
        "\\usepackage{geometry}\n"
        "\\geometry{margin=1in}\n"
        f"\\title{{{title}}}\n"
        "\\date{}\n"
        "\\begin{document}\n"
        "\\maketitle\n\n"
        f"{joined}\n\n"
        "\\end{document}\n"
    )


def generate_structured_document(
    *,
    notebook_id: str,
    page_id: str | None,
    page_images_base64: list[str],
    language: str,
    mode: str = "faithful_clean",
    router: LlmPort,
    vault: VaultRepository,
) -> GenerateStructuredDocResponse:
    """Transform handwritten notebook page(s) via OCR + LLM into a clean structured editorial document."""
    doc = vault.get_studio_notebook(notebook_id)
    if doc is None:
        raise LookupError(f"Notebook '{notebook_id}' not found")

    target_pages = (
        [p for p in doc["pages"] if str(p["id"]) == page_id]
        if page_id
        else list(doc["pages"])
    )
    if not target_pages:
        raise LookupError("No matching pages found for structured document conversion")

    text_chunks: list[str] = []
    for p in target_pages:
        idx = int(p.get("page_index", 0)) + 1
        page_parts: list[str] = []
        if str(p.get("ocr_markdown") or "").strip():
            page_parts.append(str(p["ocr_markdown"]).strip())
        for ob in p.get("objects") or []:
            odata = ob.get("data") or {}
            otype = str(ob.get("object_type") or "")
            if otype == "latex" and odata.get("latex"):
                page_parts.append(f"$$\n{odata['latex']}\n$$")
            elif otype == "text" and odata.get("text"):
                page_parts.append(str(odata["text"]))
            elif otype == "socratic_note" and odata.get("marginal_note"):
                page_parts.append(f"> **Nota socrática:** {odata['marginal_note']}")
        if page_parts:
            text_chunks.append(f"## Página {idx}\n\n" + "\n\n".join(page_parts))

    combined_seed = "\n\n".join(text_chunks).strip()
    lang_label = "Spanish" if language == "es" else "English"
    is_enriched = mode == "enriched_study"
    mode_rules = (
        "MODE: ENRICHED STUDY. Transcribe 100% faithfully what is written/drawn on the page first "
        "(exact title, nested bullet hierarchy for arrow trees, LaTeX equations, and inline <svg viewBox='0 0 420 240'> redrawings of any hand-drawn plots/diagrams). "
        "Place any brief clarifying definitions or study notes ONLY inside clearly separated callouts starting with '> **Nota de apoyo:** '."
        if is_enriched
        else "MODE: FAITHFUL CLEAN. Transcribe ONLY and EXACTLY what is visibly written/drawn on the page. "
        "Preserve exact title, arrow/branching hierarchies using nested Markdown lists (2 spaces per level), "
        "clean LaTeX math ($...$ inline, $$...$$ display), and redraw any hand-drawn scatter/plot/diagram faithfully as inline <svg viewBox='0 0 420 240'>...</svg>. "
        "DO NOT invent extra definitions, paragraphs, or unrelated text."
    )
    markdown_out = ""

    if page_images_base64 and router.has_ready_model("vision_realtime"):
        sections: list[str] = []
        sys_prompt = (
            f"You are an academic LaTeX & editorial typesetter writing in {lang_label}. "
            f"{mode_rules} "
            'Return ONLY valid JSON: {"markdown": "..."}'
        )
        for i, img_b64 in enumerate(page_images_base64[:12]):
            try:
                raw_bytes = base64.b64decode(img_b64)
                with tempfile.NamedTemporaryFile(suffix=".png", delete=True) as tmp:
                    tmp.write(raw_bytes)
                    tmp.flush()
                    res = router.inspect_image_json(
                        "vision_realtime",
                        Path(tmp.name),
                        sys_prompt,
                        f"Convert page {i + 1} of '{doc['title']}' into a clean structured editorial document.",
                    )
                md = str(res.get("markdown") or "").strip()
                if md:
                    sections.append(md)
            except Exception:
                continue
        if sections:
            markdown_out = "\n\n---\n\n".join(sections)

    if not markdown_out and combined_seed and router.has_ready_model("pedagogical_architect"):
        try:
            sys_prompt = (
                f"You are an editorial academic typesetter in {lang_label}. "
                "Restructure the provided raw notes into clean publication-grade Markdown with headings, "
                "LaTeX equations ($...$ and $$...$$), and callouts (> **Definición:**, > **Teorema:**). "
                'Return ONLY valid JSON: {"markdown": "..."}'
            )
            res = router.complete_json(
                "pedagogical_architect",
                sys_prompt,
                f"Title: {doc['title']}\n\nRaw content:\n{combined_seed}",
            )
            markdown_out = str(res.get("markdown") or "").strip()
        except Exception:
            markdown_out = ""

    if not markdown_out:
        if combined_seed:
            markdown_out = structure_notes_locally(
                str(doc["title"]),
                combined_seed,
                language=language,
                mode=mode,
            )
        else:
            stroke_total = sum(len(p.get("strokes") or []) for p in target_pages)
            markdown_out = (
                f"# {doc['title']}\n\n"
                f"> **Nota:** Se detectaron {stroke_total} trazos manuscritos en {len(target_pages)} página(s). "
                "Configura una clave gratuita de Gemini en Ajustes o conecta tu Mac para OCR manuscrito completo.\n"
            )

    if page_id:
        vault.set_page_structured_doc(page_id, markdown_out)
    else:
        vault.update_studio_notebook(notebook_id, structured_doc_markdown=markdown_out)

    now_iso = datetime.now(UTC).isoformat()
    return GenerateStructuredDocResponse(
        ok=True,
        notebook_id=notebook_id,
        page_id=page_id,
        markdown=markdown_out,
        latex_document=_markdown_to_latex_document(str(doc["title"]), markdown_out),
        updated_at=now_iso,
    )


def generate_flashcards_now(
    *,
    folder_ids: list[str],
    notebook_ids: list[str],
    max_cards_per_notebook: int,
    language: str,
    router: LlmPort,
    vault: VaultRepository,
    db_lock: threading.Lock | None = None,
) -> GenerateFlashcardsNowResponse:
    """Immediately distill flashcards from selected folders or notebooks without waiting for nightly cron."""
    from studio_worker.adapters.local_models import get_local_registry

    lock_ctx = db_lock if db_lock is not None else contextlib.nullcontext()
    with lock_ctx:
        target_nbs = vault.list_notebooks_for_flashcard_generation(
            folder_ids=folder_ids,
            notebook_ids=notebook_ids,
        )
    if not target_nbs:
        return GenerateFlashcardsNowResponse(
            ok=True,
            processed_notebooks=0,
            created_cards=0,
            card_ids=[],
            message="No hay cuadernos seleccionados para generar flashcards.",
        )

    created_ids: list[str] = []
    processed = 0
    lang_label = "academic Spanish" if language == "es" else "academic English"

    # Never trigger a slow HuggingFace fastembed download during interactive generation;
    # only embed if the local embedding model is already warm in RAM.
    embed_loaded_in_ram = False
    with contextlib.suppress(Exception):
        reg_status = get_local_registry().status()
        embed_loaded_in_ram = bool(reg_status.get("embeddings", {}).get("loaded"))

    for nb_summary in target_nbs:
        with lock_ctx:
            doc = vault.get_studio_notebook(str(nb_summary["id"]))
        if doc is None:
            continue
        content_parts: list[str] = []
        if str(doc.get("structured_doc_markdown") or "").strip():
            content_parts.append(str(doc["structured_doc_markdown"]).strip())
        first_page_id: str | None = None
        for p in doc.get("pages") or []:
            if first_page_id is None:
                first_page_id = str(p["id"])
            for field in ("structured_doc_markdown", "ocr_markdown"):
                if str(p.get(field) or "").strip():
                    content_parts.append(str(p[field]).strip())
            for ob in p.get("objects") or []:
                odata = ob.get("data") or {}
                for k in ("latex", "text", "marginal_note"):
                    if odata.get(k):
                        content_parts.append(str(odata[k]))

        corpus = "\n\n".join(content_parts).strip()
        if not corpus:
            corpus = f"Cuaderno: {doc['title']} ({doc['subject_area']})."
        processed += 1

        raw_cards: list[dict[str, Any]] = []
        concept_title = str(doc["title"])
        summary_latex = corpus[:400]

        if router.has_ready_model("pedagogical_architect"):
            try:
                sys_prompt = (
                    f"You are Kandly's pedagogical architect for {doc['subject_area']}. "
                    f"Generate up to {max_cards_per_notebook} high-rigor active-recall FSRS flashcards in {lang_label}. "
                    'Return ONLY valid JSON: {"concept_title":"...","summary_latex":"...",'
                    '"cards":[{"title":"...","archetype":"oral_synthesis|hypothesis_breaker|visual_prediction|semantic_bridge",'
                    '"prompt_latex":"...","formal_synthesis_latex":"...","glossary_terms":["..."],'
                    '"atomic_rubric":{"propositions":[{"id":"p1","statement":"...","required":true,"weight":0.5}],'
                    '"common_misconception":"..."}}]}'
                )
                raw = router.complete_json(
                    "pedagogical_architect",
                    sys_prompt,
                    f"Notebook: {doc['title']}\n\nStudy material:\n{corpus[:8000]}",
                )
                concept_title = str(raw.get("concept_title") or doc["title"]).strip()
                summary_latex = str(raw.get("summary_latex") or summary_latex).strip()
                raw_cards = list(raw.get("cards") or [])[:max_cards_per_notebook]
            except Exception:
                raw_cards = []

        embed_ready = False
        if embed_loaded_in_ram:
            with contextlib.suppress(KeyError):
                embed_ready = router.has_ready_model("embeddings")

        def _embed_fn(texts: list[str]) -> list[list[float]]:
            return router.embed_texts(texts)

        if not raw_cards:
            with lock_ctx:
                existing_concepts = vault.list_concepts_for_notebook(None)
            local_res = distill_flashcards_locally(
                title=str(doc["title"]),
                subject_area=str(doc["subject_area"]),
                corpus=corpus,
                language=language,
                max_cards=max_cards_per_notebook,
                notebook_id=str(doc["id"]),
                existing_concepts=existing_concepts,
                embed_fn=_embed_fn if embed_ready else None,
            )
            concept_title = str(local_res.get("concept_title") or doc["title"]).strip()
            summary_latex = str(local_res.get("summary_latex") or summary_latex).strip()
            raw_cards = list(local_res.get("cards") or [])[:max_cards_per_notebook]

        concept_embedding: list[float] = []
        if embed_ready:
            try:
                vecs = router.embed_texts([f"{concept_title}\n{summary_latex}"])
                if vecs and vecs[0]:
                    concept_embedding = [float(x) for x in vecs[0]]
            except Exception:
                concept_embedding = []

        with lock_ctx:
            concept_id = vault.insert_concept(
                notebook_id=str(doc["id"]),
                page_id=first_page_id,
                title=concept_title,
                subject_area=str(doc["subject_area"]),
                language=language,
                summary_latex=summary_latex,
                importance_score=0.82,
                embedding=concept_embedding,
            )
        for rc in raw_cards:
            archetype = str(rc.get("archetype", "oral_synthesis"))
            if archetype not in ("oral_synthesis", "hypothesis_breaker", "visual_prediction", "semantic_bridge"):
                archetype = "oral_synthesis"
            cid = str(uuid.uuid4())
            front_svg_path: str | None = rc.get("front_svg_path")
            back_svg_path: str | None = rc.get("back_svg_path")
            graphic_engine: str | None = rc.get("graphic_engine")
            front_svg_content = str(rc.get("front_svg_content") or "")
            back_svg_content = str(rc.get("back_svg_content") or "")
            if front_svg_content and back_svg_content:
                card_gfx_dir = vault.vault_dir / "graphics" / "cards" / cid
                card_gfx_dir.mkdir(parents=True, exist_ok=True)
                fp = card_gfx_dir / "front.svg"
                bp = card_gfx_dir / "back.svg"
                fp.write_text(front_svg_content, encoding="utf-8")
                bp.write_text(back_svg_content, encoding="utf-8")
                front_svg_path = str(fp)
                back_svg_path = str(bp)
                graphic_engine = graphic_engine or "local_svg"

            card_payload: dict[str, Any] = {
                "id": cid,
                "concept_id": concept_id,
                "archetype": archetype,
                "language": language,
                "title": str(rc.get("title") or concept_title).strip(),
                "prompt_latex": str(rc.get("prompt_latex") or concept_title).strip(),
                "formal_synthesis_latex": str(rc.get("formal_synthesis_latex") or summary_latex).strip(),
                "atomic_rubric": rc.get("atomic_rubric")
                or {"propositions": [], "common_misconception": ""},
                "glossary_terms": [str(g) for g in (rc.get("glossary_terms") or [])],
                "front_svg_path": front_svg_path,
                "back_svg_path": back_svg_path,
                "graphic_engine": graphic_engine,
                "status": "active",
                "anchor_page_id": first_page_id,
            }
            with lock_ctx:
                vault.insert_card(card_payload, create_initial_fsrs_state())
                vault.write_card_markdown(card_payload)
            created_ids.append(cid)

    return GenerateFlashcardsNowResponse(
        ok=True,
        processed_notebooks=processed,
        created_cards=len(created_ids),
        card_ids=created_ids,
        message=f"Generadas {len(created_ids)} flashcard(s) desde {processed} cuaderno(s).",
    )
