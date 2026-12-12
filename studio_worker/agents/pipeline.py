"""Pedagogical synthesis pipeline: OCR -> Concepts -> Embeddings/Interleaving -> Cards & Audited SVGs."""

from __future__ import annotations

import hashlib
import json
import re
import uuid
import zipfile
from dataclasses import dataclass, field
from datetime import date
from pathlib import Path
from typing import Any

from studio_worker.agents.router import ModelRouter
from studio_worker.config import AppConfig
from studio_worker.db.local_vault import LocalVault
from studio_worker.graphics.compiler import compile_with_visual_healing
from studio_worker.ingest.collanote import (
    _read_cnote_metadata,
    _sorted_cpage_names,
    render_cpage_to_png,
    render_pdf_page_to_png,
    scan_sources,
)
from studio_worker.ingest.state_db import StateDB
from studio_worker.pedagogy.fsrs_scheduler import create_initial_fsrs_state


@dataclass(slots=True)
class ProcessSummary:
    notebook_title: str
    language: str
    subject_area: str
    pages_processed: int
    concepts_extracted: int
    concepts_deduplicated: int
    cards_created: int
    cards_active: int
    cards_backlog: int
    card_ids: list[str] = field(default_factory=list)


def _extract_tikzpicture_only(code: str) -> str:
    """Strip accidental document wrappers and restore any JSON-unescaped control chars."""
    text = (code or "").strip()
    text = (
        text.replace("\x08egin", "\\begin")
        .replace("\x08ra", "\\bra")
        .replace("\x0crac", "\\frac")
        .replace("\x0cill", "\\fill")
        .replace("\x0dight", "\\right")
        .replace("\tcolor", "\\tcolor")
        .replace("\text", "\\text")
        .replace("\tikz", "\\tikz")
    )
    if text.startswith("```"):
        text = re.sub(r"^```(?:latex|tex)?\s*", "", text)
        text = re.sub(r"\s*```$", "", text).strip()
    m = re.search(r"(\\begin\{tikzpicture\}[\s\S]*\\end\{tikzpicture\})", text)
    return m.group(1) if m else text


def _strip_python_fences(code: str) -> str:
    text = (code or "").strip()
    if text.startswith("```"):
        text = re.sub(r"^```(?:python|py)?\s*", "", text)
        text = re.sub(r"\s*```$", "", text).strip()
    return text


def extract_page_knowledge(
    png_path: Path,
    notebook_title: str,
    router: ModelRouter,
) -> dict[str, Any]:
    """Read handwritten page PNG and extract clean Markdown+LaTeX plus high-value concepts."""
    system_prompt = """You are a rigorous mathematical, physics, and computer science tutor analyzing a student's handwritten notebook page.
Follow these strict rules:
1. MIRROR LANGUAGE POLICY: Detect the primary language of the handwritten page ("en" or "es"). Write ALL extracted text, concept titles, summaries, and visual goals in that exact language.
2. DISCIPLINARY TITLES ONLY: Never use generic meta-labels like "Review", "Question 1", "Concepto clave". Use precise disciplinary titles (e.g., "Unitary Evolution and Norm Preservation", "Teorema de Cauchy-Goursat").
3. HIGH-VALUE EXTRACTION: Extract only the 1 to 3 highest-leverage structural concepts (invariants, formal definitions, core theorems, algorithms, or critical distinctions). Do NOT create trivial arithmetic cards.
4. GRAPHIC PLANNING: Prefer "tikz" for geometric diagrams, state spaces, quantum circuits, vector comparisons, or commutative/structural diagrams; prefer "matplotlib" for phase portraits, PDE fields, spectra, or numerical curves; use "none" only if purely algebraic with zero visual intuition.
5. Return ONLY valid JSON matching this schema:
{
  "language": "en" | "es",
  "subject_area": "physics" | "mathematics" | "computer_science" | "interdisciplinary",
  "clean_markdown_latex": "Clean transcription of the page in Markdown with $...$ and $$...$$ math.",
  "concepts": [
    {
      "title": "Disciplinary title in detected language",
      "summary_latex": "Rigorous formal synthesis with LaTeX",
      "importance_score": 0.90,
      "glossary_terms": ["3 to 6 technical terms for speech-to-text hints"],
      "recommended_archetype": "oral_synthesis" | "hypothesis_breaker" | "visual_prediction",
      "graphic_plan": {
        "engine": "tikz" | "matplotlib" | "none",
        "visual_goal": "Specific visual comparison or diagram to illustrate this concept"
      }
    }
  ]
}"""

    user_prompt = (
        f"Notebook title: '{notebook_title}'. "
        "Transcribe this handwritten page cleanly and distill its highest-value structural concepts."
    )
    return router.inspect_image_json(
        role="vision_ingestor",
        image_path=png_path,
        system_prompt=system_prompt,
        user_prompt=user_prompt,
    )


def _author_card_payload(
    concept: dict[str, Any],
    archetype: str,
    bridge_concept: dict[str, Any] | None,
    router: ModelRouter,
) -> dict[str, Any]:
    lang = concept["language"]
    graphic_engine = (concept.get("graphic_plan") or {}).get("engine", "none")
    visual_goal = (concept.get("graphic_plan") or {}).get("visual_goal", "")

    bridge_block = ""
    if bridge_concept is not None and archetype == "semantic_bridge":
        bridge_block = (
            f"\nINTERLEAVING BRIDGE CONCEPT (from '{bridge_concept['notebook_title']}'):\n"
            f"- Title: {bridge_concept['title']}\n"
            f"- Summary: {bridge_concept['summary_latex']}\n"
            "Design a prompt that forces the student to connect or contrast the current concept with this prior concept WITHOUT naming which theorem or tool to apply.\n"
        )

    system_prompt = f"""You are an editorial pedagogical architect inspired by Geometry_and_Physics (Concrete -> Abstract fading, Productive Failure, Protégé Effect).
Write ALL card text, rubric statements, and figure labels strictly in language '{lang}' ({'English' if lang == 'en' else 'Spanish'}).
NO generic school labels ("Pregunta", "Repaso", "Activity"). Keep titles 100% disciplinary.

GRAPHIC ENGINE RULES (when graphic_engine == "{graphic_engine}"):
- If "tikz": emit ONLY a single \\begin{{tikzpicture}}...\\end{{tikzpicture}} block (NO \\documentclass, NO \\begin{{document}}).
  Use ONLY macros/styles from study_graphics.sty:
  - Colors: blackmain, orangeacc, creambg, orangebg, graymuted, navyaccent
  - Styles: vecmain, vecaux, axisline, dashedsym
  - Macros: \\R, \\C, \\Z, \\N, \\ket{{}}, \\bra{{}}, \\braket{{}}{{}}, \\ketbra{{}}{{}}, \\ox, \\U, \\SU, \\SO, \\Orth, \\GL, \\Tr, \\extd, \\Hilb, \\Span
  - Put `fill=creambg, inner sep=1.5pt` on nodes near lines/curves/axes to guarantee ZERO label overlaps.
  - Keep coordinates compact (width <= 12cm total) and use side-by-side panels (a) / (b) via `\\begin{{scope}}[xshift=-3.8cm]` and `xshift=3.8cm` when contrasting valid vs counterexample.
  - NEVER put \\vec{{}} on Greek letters and NEVER use math-mode font commands like \\scriptscriptstyle in TikZ `font=...` (use \\scriptsize or \\footnotesize). Keep text clean; avoid fragile special macros.
- If "matplotlib": emit a complete standalone Python script that imports `os, numpy as np, matplotlib.pyplot as plt` and `from lab_style import BLACK_MAIN, ORANGE_ACC, CREAM_BG, NAVY_ACC, GRAY_MUTED, apply_course_style, setup_2d_axes, draw_vec2d, draw_polygon2d, save_editorial_figure`, calls `apply_course_style(dpi=150)`, builds a clean figure without overlapping titles/labels, and ends with `save_editorial_figure(fig, os.environ["OUTPUT_SVG"], os.environ["OUTPUT_PNG"], dpi=220)` and `plt.close(fig)`.

Return ONLY valid JSON (escape every LaTeX backslash inside JSON strings as \\\\, e.g. \\\\begin, \\\\frac, \\\\ket, \\\\right):
{{
  "title": "100% disciplinary title in '{lang}'",
  "prompt_latex": "Active recall prompt (for oral_synthesis, hypothesis_breaker, visual_prediction, or semantic_bridge). Use $...$ for inline math.",
  "formal_synthesis_latex": "Rigorous formal answer + intuition in '{lang}' with LaTeX.",
  "atomic_rubric": {{
    "propositions": [
      {{"id": "p1", "statement": "Verifiable atomic condition 1", "required": true, "weight": 0.4}},
      {{"id": "p2", "statement": "Verifiable atomic condition 2", "required": true, "weight": 0.35}},
      {{"id": "p3", "statement": "Nuance / boundary / consequence", "required": false, "weight": 0.25}}
    ],
    "common_misconception": "Typical student error to watch out for"
  }},
  "glossary_terms": ["key", "technical", "terms"],
  "front_graphic_code": "Only for visual_prediction (unsolved setup), otherwise empty string",
  "back_graphic_code": "Full explanatory diagram code in '{graphic_engine}', or empty string if graphic_engine is none"
}}"""

    user_prompt = (
        f"Archetype: {archetype}\n"
        f"Concept title: {concept['title']}\n"
        f"Subject area: {concept['subject_area']}\n"
        f"Formal summary: {concept['summary_latex']}\n"
        f"Glossary hints: {json.dumps(concept.get('glossary_terms', []))}\n"
        f"Graphic engine: {graphic_engine}\n"
        f"Visual goal: {visual_goal}\n"
        f"{bridge_block}"
    )
    return router.complete_json("pedagogical_architect", system_prompt, user_prompt)


def _build_repair_callback(engine: str, router: ModelRouter):
    def _repair(broken_code: str, error_feedback: str) -> str:
        res = router.complete_json(
            role="pedagogical_architect",
            system_prompt=(
                f"Fix the following {engine} editorial graphic code based on the compiler/visual-critic feedback. "
                "Preserve the Geometry_and_Physics palette (creambg, orangeacc, navyaccent, blackmain) and ensure ZERO overlapping labels. "
                'Return ONLY JSON: {"fixed_code": "..."}'
            ),
            user_prompt=f"Feedback:\n{error_feedback}\n\nCode:\n{broken_code}",
        )
        fixed = res.get("fixed_code", broken_code)
        return _extract_tikzpicture_only(fixed) if engine == "tikz" else _strip_python_fences(fixed)

    return _repair


def _compile_card_graphic(
    code: str,
    engine: str,
    card_dir: Path,
    stem: str,
    cfg: AppConfig,
    router: ModelRouter,
) -> tuple[str | None, str | None, str]:
    cleaned = _extract_tikzpicture_only(code) if engine == "tikz" else _strip_python_fences(code)
    if not cleaned:
        return None, None, ""
    res = compile_with_visual_healing(
        engine=engine,
        initial_code=cleaned,
        output_dir=card_dir,
        stem=stem,
        cfg=cfg,
        router=router,
        repair_callback=_build_repair_callback(engine, router),
        max_attempts=3,
    )
    if res.success and res.svg_path and res.png_path:
        return str(res.svg_path), str(res.png_path), res.source_path.read_text(encoding="utf-8") if res.source_path else cleaned
    return None, None, cleaned


def process_notebook(
    query: str,
    cfg: AppConfig,
    router: ModelRouter,
    vault: LocalVault,
    state_db: StateDB,
    pages: list[int] | None = None,
    max_cards: int | None = None,
    force: bool = False,
) -> ProcessSummary:
    """Ingest, distill, embed, deduplicate, author cards, and compile VLM-audited SVGs."""
    items = scan_sources(cfg, state_db=state_db, include_excluded=False)
    matches = [it for it in items if it.status == "local_ready" and query.lower() in it.relative_name.lower()]
    if not matches:
        raise FileNotFoundError(f"No local_ready notebook or PDF matching '{query}'")

    target = matches[0]
    nb_title = target.path.stem
    slug = re.sub(r"[^a-zA-Z0-9_-]+", "_", nb_title.strip()).strip("_") or "notebook"
    preview_dir = cfg.paths.vault_dir / "ingested_previews" / slug

    # Determine page keys to process
    page_entries: list[tuple[int, str, str, int]] = []  # (idx, page_key, hash, stroke_count)
    if target.source_type == "collanote":
        with zipfile.ZipFile(target.path, "r") as zf:
            cpages = _sorted_cpage_names(zf.namelist())
            for cpage_name in cpages:
                idx = int(cpage_name[:-6]) if cpage_name[:-6].isdigit() else 0
                if pages is not None and idx not in pages:
                    continue
                raw_bytes = zf.read(cpage_name)
                phash = hashlib.sha256(raw_bytes).hexdigest()
                if not force and not state_db.has_page_changed(str(target.path), cpage_name, phash):
                    continue
                try:
                    sc = int(json.loads(raw_bytes.decode("utf-8")).get("strokeCountBeforeSaving", 0))
                except Exception:
                    sc = 0
                page_entries.append((idx, cpage_name, phash, sc))
    else:
        import pymupdf as fitz

        with fitz.open(target.path) as doc:
            for idx in range(doc.page_count):
                if pages is not None and idx not in pages:
                    continue
                pkey = f"pdf_page_{idx}"
                phash = hashlib.sha256(doc[idx].get_text("rawdict").__repr__().encode("utf-8")).hexdigest()
                if not force and not state_db.has_page_changed(str(target.path), pkey, phash):
                    continue
                page_entries.append((idx, pkey, phash, 0))

    if not page_entries:
        raise RuntimeError(f"No matching unprocessed pages for '{nb_title}' (pass --force to reprocess).")

    nb_id: str | None = None
    nb_lang = "en"
    nb_subject = "interdisciplinary"
    candidate_concepts: list[dict[str, Any]] = []
    concepts_extracted = 0
    concepts_dedup = 0

    for idx, pkey, phash, sc in page_entries:
        out_png = preview_dir / f"{idx}.png"
        if target.source_type == "collanote":
            render_cpage_to_png(target.path, pkey, out_png, scale=2.0, supersample=2)
        else:
            render_pdf_page_to_png(target.path, idx, out_png, dpi=220)

        extracted = extract_page_knowledge(out_png, nb_title, router)
        nb_lang = extracted.get("language", "en")
        nb_subject = extracted.get("subject_area", "interdisciplinary")
        clean_md = extracted.get("clean_markdown_latex", "")

        if nb_id is None:
            nb_id = vault.upsert_notebook(
                source_type=target.source_type,
                source_path=str(target.path),
                title=nb_title,
                subject_area=nb_subject,
                language=nb_lang,
            )

        page_id = vault.upsert_note_page(
            notebook_id=nb_id,
            page_index=idx,
            external_page_id=pkey,
            content_hash=phash,
            stroke_count=sc,
            ocr_markdown=clean_md,
        )
        vault.write_page_markdown(nb_title, idx, nb_lang, nb_subject, clean_md)

        raw_concepts = extracted.get("concepts", [])
        concepts_extracted += len(raw_concepts)
        if raw_concepts:
            embed_inputs = [f"{c['title']}\n{c['summary_latex']}" for c in raw_concepts]
            embeddings = router.embed_texts(embed_inputs)
            for c, emb in zip(raw_concepts, embeddings):
                dup = vault.find_duplicate_concept(emb, threshold=0.90)
                if dup is not None and not force:
                    concepts_dedup += 1
                    continue
                c_id = vault.insert_concept(
                    notebook_id=nb_id,
                    page_id=page_id,
                    title=c["title"],
                    subject_area=nb_subject,
                    language=nb_lang,
                    summary_latex=c["summary_latex"],
                    importance_score=float(c.get("importance_score", 0.7)),
                    embedding=emb,
                )
                c["concept_id"] = c_id
                c["notebook_id"] = nb_id
                c["page_id"] = page_id
                c["language"] = nb_lang
                c["subject_area"] = nb_subject
                c["embedding"] = emb
                candidate_concepts.append(c)

    # Sort by pedagogical importance and apply daily active budget + interleaving
    candidate_concepts.sort(key=lambda x: float(x.get("importance_score", 0.5)), reverse=True)
    if max_cards is not None:
        candidate_concepts = candidate_concepts[:max_cards]

    active_today = vault.count_active_cards_released_today()
    daily_limit = cfg.study.max_new_cards_per_day
    cards_created = 0
    cards_active = 0
    cards_backlog = 0
    card_ids: list[str] = []

    for pos, concept in enumerate(candidate_concepts):
        bridge = vault.find_interleaving_bridge(
            embedding=concept["embedding"],
            exclude_notebook_id=concept["notebook_id"],
            exclude_page_id=concept["page_id"],
        )
        use_bridge = bridge is not None and (pos % 4 == 3 or (len(candidate_concepts) > 1 and pos == len(candidate_concepts) - 1))
        archetype = "semantic_bridge" if use_bridge else concept.get("recommended_archetype", "oral_synthesis")
        if archetype not in ("oral_synthesis", "hypothesis_breaker", "visual_prediction", "semantic_bridge"):
            archetype = "oral_synthesis"

        payload = _author_card_payload(
            concept=concept,
            archetype=archetype,
            bridge_concept=bridge if use_bridge else None,
            router=router,
        )

        card_id = str(uuid.uuid4())
        card_dir = cfg.paths.vault_dir / "graphics" / "cards" / card_id
        graphic_engine = (concept.get("graphic_plan") or {}).get("engine", "none")

        front_svg = front_png = back_svg = back_png = None
        saved_source = ""
        if graphic_engine in ("tikz", "matplotlib"):
            front_code = payload.get("front_graphic_code") or ""
            if front_code.strip() and archetype == "visual_prediction":
                front_svg, front_png, _ = _compile_card_graphic(
                    front_code, graphic_engine, card_dir, "front", cfg, router
                )
            back_code = payload.get("back_graphic_code") or ""
            if back_code.strip():
                back_svg, back_png, saved_source = _compile_card_graphic(
                    back_code, graphic_engine, card_dir, "back", cfg, router
                )
        else:
            graphic_engine = None

        is_active = active_today < daily_limit
        status = "active" if is_active else "backlog"
        if is_active:
            active_today += 1
            cards_active += 1
        else:
            cards_backlog += 1

        card_record = {
            "id": card_id,
            "concept_id": concept["concept_id"],
            "bridge_concept_id": bridge["id"] if (use_bridge and bridge) else None,
            "archetype": archetype,
            "language": concept["language"],
            "title": payload["title"],
            "prompt_latex": payload["prompt_latex"],
            "formal_synthesis_latex": payload["formal_synthesis_latex"],
            "atomic_rubric": payload["atomic_rubric"],
            "glossary_terms": payload.get("glossary_terms") or concept.get("glossary_terms", []),
            "front_svg_path": front_svg,
            "front_png_path": front_png,
            "back_svg_path": back_svg,
            "back_png_path": back_png,
            "graphic_engine": graphic_engine,
            "graphic_source_code": saved_source,
            "status": status,
            "scheduled_release_date": date.today().isoformat(),
        }
        vault.insert_card(card_record, create_initial_fsrs_state())
        vault.write_card_markdown(card_record)
        cards_created += 1
        card_ids.append(card_id)

    for idx, pkey, phash, sc in page_entries:
        state_db.mark_page_processed(str(target.path), pkey, phash, stroke_count=sc)

    return ProcessSummary(
        notebook_title=nb_title,
        language=nb_lang,
        subject_area=nb_subject,
        pages_processed=len(page_entries),
        concepts_extracted=concepts_extracted,
        concepts_deduplicated=concepts_dedup,
        cards_created=cards_created,
        cards_active=cards_active,
        cards_backlog=cards_backlog,
        card_ids=card_ids,
    )
