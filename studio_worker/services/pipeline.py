"""Resumable 6-stage synthesis pipeline: extract -> distill -> rubric -> graphic -> audit -> persist."""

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

import structlog

from studio_worker.adapters.collanote_reader import (
    compute_pdf_page_hash,
    render_cpage_to_png,
    render_pdf_page_to_png,
    scan_sources,
    sorted_cpage_names,
)
from studio_worker.adapters.graphic_compiler import (
    GraphicBuildResult,
    compile_matplotlib,
    compile_tikz,
)
from studio_worker.adapters.llm_router import LlmPort
from studio_worker.adapters.state_store import StateStore
from studio_worker.adapters.vault_sqlite import VaultRepository
from studio_worker.config import AppConfig
from studio_worker.domain.fsrs import create_initial_fsrs_state
from studio_worker.services.flashcard_calibrator import (
    format_synthesis_with_support_note,
)

logger = structlog.get_logger(__name__)

_LATEX_CONTROL_REPAIRS = (
    ("\x08egin", "\\begin"),
    ("\x08ra", "\\bra"),
    ("\x08eta", "\\beta"),
    ("\x0crac", "\\frac"),
    ("\x0cill", "\\fill"),
    ("\x0corall", "\\forall"),
    ("\x0dight", "\\right"),
    ("\x0dho", "\\rho"),
    ("\tcolor", "\\tcolor"),
    ("\text", "\\text"),
    ("\tikz", "\\tikz"),
    ("\theta", "\\theta"),
    ("\times", "\\times"),
    ("\tau", "\\tau"),
    ("\to", "\\to"),
    ("\nabla", "\\nabla"),
)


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


def repair_latex_control_chars(code: str) -> str:
    """Restore LaTeX backslash sequences corrupted by raw JSON string escape decoding."""
    text = (code or "").strip()
    for broken, fixed in _LATEX_CONTROL_REPAIRS:
        text = text.replace(broken, fixed)
    return text


def extract_tikzpicture_only(code: str) -> str:
    """Strip wrappers/fences and restore LaTeX control chars inside TikZ source."""
    text = repair_latex_control_chars(code)
    if text.startswith("```"):
        text = re.sub(r"^```(?:latex|tex)?\s*", "", text)
        text = re.sub(r"\s*```$", "", text).strip()
    m = re.search(r"(\\begin\{tikzpicture\}[\s\S]*\\end\{tikzpicture\})", text)
    return m.group(1) if m else text


def strip_python_fences(code: str) -> str:
    text = repair_latex_control_chars(code)
    if text.startswith("```"):
        text = re.sub(r"^```(?:python|py)?\s*", "", text)
        text = re.sub(r"\s*```$", "", text).strip()
    return text


# --- Stage 1: EXTRACT ---
def stage_extract(
    png_path: Path,
    notebook_title: str,
    router: LlmPort,
) -> dict[str, Any]:
    """Read handwritten page PNG and extract clean Markdown+LaTeX plus high-value concepts."""
    system_prompt = """You are a rigorous mathematical, physics, and computer science tutor analyzing a student's handwritten notebook page.
Follow these strict rules:
1. MIRROR LANGUAGE POLICY: Detect the primary language of the handwritten page ("en" or "es"). Write ALL extracted text, concept titles, summaries, and visual goals in that exact language.
2. DISCIPLINARY TITLES ONLY: Never use generic meta-labels like "Review", "Question 1", "Concepto clave". Use precise disciplinary titles (e.g., "Unitary Evolution and Norm Preservation", "Teorema de Cauchy-Goursat").
3. SOURCE-GROUNDED & PROPORTIONAL EXTRACTION: Extract ONLY concepts explicitly written on the page (1 concept for a brief note/definition, up to 3 only on dense multi-concept pages). NEVER extrapolate unmentioned theorems, equivalent matrix identities, or derivations into `summary_latex`. Preserve the student's exact notation. Do NOT create trivial arithmetic cards.
4. GRAPHIC PLANNING & ARCHETYPE: Prefer "tikz" for geometric diagrams, state spaces, quantum circuits, vector comparisons, or commutative/structural diagrams; prefer "matplotlib" for phase portraits, PDE fields, spectra, or numerical curves; use "none" when purely algebraic or brief with no diagram on the page. Recommend "visual_prediction" ONLY when the page contains a diagram/plot or `graphic_plan.engine` is not "none".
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


# Alias preserving public helper name
extract_page_knowledge = stage_extract


# --- Stage 2: DISTILL ---
def stage_distill(
    extracted: dict[str, Any],
    source_path: str,
    page_index: int,
    page_key: str,
    page_hash: str,
    stroke_count: int,
    source_type: str,
    notebook_title: str,
    vault: VaultRepository,
    router: LlmPort,
    force: bool = False,
) -> tuple[str, list[dict[str, Any]], int, int]:
    """Persist page markdown, compute embeddings, deduplicate, and insert concepts."""
    nb_lang = str(extracted.get("language", "en"))
    if nb_lang not in ("en", "es"):
        nb_lang = "en"
    nb_subject = str(extracted.get("subject_area", "interdisciplinary"))
    if nb_subject not in ("physics", "mathematics", "computer_science", "interdisciplinary"):
        nb_subject = "interdisciplinary"
    clean_md = str(extracted.get("clean_markdown_latex", ""))

    nb_id = vault.upsert_notebook(
        source_type=source_type,
        source_path=source_path,
        title=notebook_title,
        subject_area=nb_subject,
        language=nb_lang,
    )
    page_id = vault.upsert_note_page(
        notebook_id=nb_id,
        page_index=page_index,
        external_page_id=page_key,
        content_hash=page_hash,
        stroke_count=stroke_count,
        ocr_markdown=clean_md,
    )
    vault.write_page_markdown(notebook_title, page_index, nb_lang, nb_subject, clean_md)

    raw_concepts = list(extracted.get("concepts", []))
    concepts_extracted = len(raw_concepts)
    concepts_dedup = 0
    distilled: list[dict[str, Any]] = []

    if raw_concepts:
        embed_inputs = [f"{c['title']}\n{c['summary_latex']}" for c in raw_concepts]
        embeddings = router.embed_texts(embed_inputs)
        for c, emb in zip(raw_concepts, embeddings, strict=False):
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
            enriched = dict(c)
            enriched["concept_id"] = c_id
            enriched["notebook_id"] = nb_id
            enriched["page_id"] = page_id
            enriched["language"] = nb_lang
            enriched["subject_area"] = nb_subject
            enriched["embedding"] = emb
            distilled.append(enriched)

    return nb_id, distilled, concepts_extracted, concepts_dedup


# --- Stage 3: RUBRIC ---
def stage_rubric(
    concept: dict[str, Any],
    archetype: str,
    bridge_concept: dict[str, Any] | None,
    router: LlmPort,
) -> dict[str, Any]:
    """Author prompt, formal synthesis, atomic rubric propositions, and graphic source code."""
    lang = str(concept["language"])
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

STRICT SOURCE GROUNDING & ATOMICITY RULES:
1. `title`, `prompt_latex`, core `formal_synthesis_latex`, and ALL `atomic_rubric.propositions` MUST come strictly from the provided concept summary (plus the provided BRIDGE CONCEPT only when archetype == "semantic_bridge"). Preserve exact notation; NEVER invent or test unmentioned theorems, equivalent identities, proofs, or classifications.
2. Keep each card atomic: 1 focused idea answerable in 15-45 seconds. `prompt_latex` must be 1-2 short natural sentences (NO multi-part `(1)(2)(3)` or `(i)(ii)(iii)` essays). Core `formal_synthesis_latex` must be 2-4 concise lines.
3. Optional `support_note`: at most 1-2 brief sentences of gentle intuition/context for the back of the card (or "" if unnecessary). No `**` Markdown bold, and NEVER reference `support_note` inside `atomic_rubric`.
4. `atomic_rubric.propositions`: 1 to 3 concrete propositions grounded strictly in the note, weights summing to 1.0.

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
  "prompt_latex": "Atomic active recall prompt (1-2 natural sentences) in '{lang}'. Use $...$ for inline math.",
  "formal_synthesis_latex": "Concise 2-4 line answer strictly grounded in the note in '{lang}' with LaTeX.",
  "support_note": "Optional 1-2 short sentences of intuition/context (or empty string). Not graded in rubric.",
  "atomic_rubric": {{
    "propositions": [
      {{"id": "p1", "statement": "Verifiable atomic condition from the note", "required": true, "weight": 0.6}},
      {{"id": "p2", "statement": "Second verifiable condition from the note", "required": false, "weight": 0.4}}
    ],
    "common_misconception": "Typical student error related to the note's condition"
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
    payload = dict(router.complete_json("pedagogical_architect", system_prompt, user_prompt))
    support_note = str(payload.pop("support_note", "") or "")
    if support_note.strip():
        payload["formal_synthesis_latex"] = format_synthesis_with_support_note(
            str(payload.get("formal_synthesis_latex") or ""),
            support_note,
            lang,
        )
    return payload


# --- Stage 4 & 5: GRAPHIC -> AUDIT ---
def _repair_graphic_code(engine: str, router: LlmPort, broken_code: str, error_feedback: str) -> str:
    res = router.complete_json(
        role="pedagogical_architect",
        system_prompt=(
            f"Fix the following {engine} editorial graphic code based on the compiler/visual-critic feedback. "
            "Preserve the Geometry_and_Physics palette (creambg, orangeacc, navyaccent, blackmain) and ensure ZERO overlapping labels. "
            'Return ONLY JSON: {"fixed_code": "..."}'
        ),
        user_prompt=f"Feedback:\n{error_feedback}\n\nCode:\n{broken_code}",
    )
    fixed = str(res.get("fixed_code", broken_code))
    return extract_tikzpicture_only(fixed) if engine == "tikz" else strip_python_fences(fixed)


def stage_graphic(
    raw_code: str,
    engine: str,
    card_dir: Path,
    stem: str,
    cfg: AppConfig,
) -> tuple[GraphicBuildResult, str]:
    """Compile initial graphic code deterministically into SVG + PNG."""
    cleaned = extract_tikzpicture_only(raw_code) if engine == "tikz" else strip_python_fences(raw_code)
    if not cleaned:
        return GraphicBuildResult(engine=engine, success=False, error_message="Empty graphic code"), ""
    if engine == "tikz":
        res = compile_tikz(cleaned, card_dir, stem, cfg)
    elif engine == "matplotlib":
        res = compile_matplotlib(cleaned, card_dir, stem, cfg)
    else:
        raise ValueError(f"Unsupported graphics engine: {engine}")
    return res, cleaned


def stage_audit(
    res: GraphicBuildResult,
    code: str,
    engine: str,
    card_dir: Path,
    stem: str,
    cfg: AppConfig,
    router: LlmPort,
    max_attempts: int = 3,
) -> tuple[str | None, str | None, str]:
    """Run VLM visual critic (or deterministic audit) with bounded repair attempts."""
    cur_res = res
    cur_code = code

    for attempt in range(1, max_attempts + 1):
        cur_res.attempts = attempt
        if not cur_res.success:
            if attempt >= max_attempts:
                return None, None, cur_code
            cur_code = _repair_graphic_code(engine, router, cur_code, cur_res.error_message)
            cur_res, cur_code = stage_graphic(cur_code, engine, card_dir, stem, cfg)
            continue

        if router.has_ready_model("visual_critic") and cur_res.png_path is not None:
            verdict = router.inspect_image_json(
                role="visual_critic",
                image_path=cur_res.png_path,
                system_prompt=(
                    "You are a strict scientific editorial graphics critic. Inspect the rendered "
                    "diagram and return JSON: {\"approved\": bool, \"issues\": [str], "
                    "\"fix_instructions\": str}. Reject if any labels overlap lines or text, "
                    "if arrows or text are clipped, or if the palette/math looks broken."
                ),
                user_prompt=f"Audit this {engine} graphic generated for stem '{stem}'.",
            )
            approved = bool(verdict.get("approved", False))
            issues = [str(x) for x in verdict.get("issues", [])]
            cur_res.audit_mode = "vlm_critic"
            cur_res.audit_approved = approved
            cur_res.audit_issues = issues
            if approved:
                saved = cur_res.source_path.read_text(encoding="utf-8") if cur_res.source_path else cur_code
                return str(cur_res.svg_path), str(cur_res.png_path), saved
            if attempt >= max_attempts:
                saved = cur_res.source_path.read_text(encoding="utf-8") if cur_res.source_path else cur_code
                return str(cur_res.svg_path), str(cur_res.png_path), saved
            feedback = str(verdict.get("fix_instructions") or "; ".join(issues))
            cur_code = _repair_graphic_code(engine, router, cur_code, f"Visual audit issues: {feedback}")
            cur_res, cur_code = stage_graphic(cur_code, engine, card_dir, stem, cfg)
            continue

        cur_res.audit_mode = "deterministic_only (GEMINI_API_KEY pending)"
        cur_res.audit_approved = cur_res.success and cur_res.has_svg_paths and not cur_res.overfull_warnings
        if cur_res.overfull_warnings:
            cur_res.audit_issues = list(cur_res.overfull_warnings)
        if cur_res.success and cur_res.svg_path and cur_res.png_path:
            saved = cur_res.source_path.read_text(encoding="utf-8") if cur_res.source_path else cur_code
            return str(cur_res.svg_path), str(cur_res.png_path), saved
        return None, None, cur_code

    return None, None, cur_code


def compile_card_graphic(
    code: str,
    engine: str,
    card_dir: Path,
    stem: str,
    cfg: AppConfig,
    router: LlmPort,
) -> tuple[str | None, str | None, str]:
    """Run graphic -> audit stages for a single card graphic asset."""
    initial_res, cleaned = stage_graphic(code, engine, card_dir, stem, cfg)
    if not cleaned and not initial_res.success:
        return None, None, ""
    return stage_audit(initial_res, cleaned, engine, card_dir, stem, cfg, router, max_attempts=3)


# --- Stage 6: PERSIST ---
def stage_persist_card(
    card_record: dict[str, Any],
    vault: VaultRepository,
) -> str:
    """Persist authored card, initial FSRS state, and Markdown mirror idempotently."""
    card_id = vault.insert_card(card_record, create_initial_fsrs_state())
    vault.write_card_markdown(card_record)
    return card_id


def _collect_page_entries(
    target_path: Path,
    source_type: str,
    state_db: StateStore,
    pages: list[int] | None,
    force: bool,
) -> list[tuple[int, str, str, int]]:
    page_entries: list[tuple[int, str, str, int]] = []
    if source_type == "collanote":
        with zipfile.ZipFile(target_path, "r") as zf:
            for cpage_name in sorted_cpage_names(zf.namelist()):
                idx = int(cpage_name[:-6]) if cpage_name[:-6].isdigit() else 0
                if pages is not None and idx not in pages:
                    continue
                raw_bytes = zf.read(cpage_name)
                phash = hashlib.sha256(raw_bytes).hexdigest()
                if not force and not state_db.has_page_changed(str(target_path), cpage_name, phash):
                    continue
                try:
                    sc = int(json.loads(raw_bytes.decode("utf-8")).get("strokeCountBeforeSaving", 0))
                except Exception:
                    sc = 0
                page_entries.append((idx, cpage_name, phash, sc))
    else:
        import pymupdf as fitz

        with fitz.open(target_path) as doc:
            for idx in range(doc.page_count):
                if pages is not None and idx not in pages:
                    continue
                pkey = f"pdf_page_{idx}"
                phash = compute_pdf_page_hash(doc[idx])
                if not force and not state_db.has_page_changed(str(target_path), pkey, phash):
                    continue
                page_entries.append((idx, pkey, phash, 0))
    return page_entries


def process_notebook(
    query: str,
    cfg: AppConfig,
    router: LlmPort,
    vault: VaultRepository,
    state_db: StateStore,
    pages: list[int] | None = None,
    max_cards: int | None = None,
    force: bool = False,
) -> ProcessSummary:
    """Execute resumable 6-stage pipeline over matching CollaNote or PDF sources."""
    items = scan_sources(cfg, state_db=state_db, include_excluded=False)
    matches = [it for it in items if it.status == "local_ready" and query.lower() in it.relative_name.lower()]
    if not matches:
        raise FileNotFoundError(f"No local_ready notebook or PDF matching '{query}'")

    target = matches[0]
    nb_title = target.path.stem
    slug = re.sub(r"[^a-zA-Z0-9_-]+", "_", nb_title.strip()).strip("_") or "notebook"
    preview_dir = cfg.paths.vault_dir / "ingested_previews" / slug

    page_entries = _collect_page_entries(target.path, target.source_type, state_db, pages, force)
    if not page_entries:
        raise RuntimeError(f"No matching unprocessed pages for '{nb_title}' (pass --force to reprocess).")

    nb_lang = "en"
    nb_subject = "interdisciplinary"
    candidate_concepts: list[dict[str, Any]] = []
    concepts_extracted = 0
    concepts_dedup = 0
    completed_concept_ids_by_page: dict[str, set[str]] = {}
    cards_created = 0
    cards_active = 0
    cards_backlog = 0
    card_ids: list[str] = []

    for idx, pkey, phash, sc in page_entries:
        checkpoint = None if force else state_db.get_checkpoint(str(target.path), pkey, phash)
        if checkpoint is not None and checkpoint["stage"] in ("distilled", "persisting"):
            cp_payload = checkpoint["payload"]
            nb_lang = str(cp_payload["nb_lang"])
            nb_subject = str(cp_payload["nb_subject"])
            distilled = list(cp_payload["concepts"])
            done_cids = set(cp_payload.get("completed_concept_ids", []))
            completed_concept_ids_by_page[pkey] = done_cids
            concepts_extracted += int(cp_payload.get("concepts_extracted", len(distilled)))
            concepts_dedup += int(cp_payload.get("concepts_dedup", 0))
            logger.info("pipeline_resuming_checkpoint", notebook=nb_title, page_key=pkey, stage=checkpoint["stage"])
        else:
            out_png = preview_dir / f"{idx}.png"
            if target.source_type == "collanote":
                render_cpage_to_png(target.path, pkey, out_png, scale=2.0, supersample=2)
            else:
                render_pdf_page_to_png(target.path, idx, out_png, dpi=220)

            extracted = stage_extract(out_png, nb_title, router)
            _, distilled, c_ext, c_dedup = stage_distill(
                extracted=extracted,
                source_path=str(target.path),
                page_index=idx,
                page_key=pkey,
                page_hash=phash,
                stroke_count=sc,
                source_type=target.source_type,
                notebook_title=nb_title,
                vault=vault,
                router=router,
                force=force,
            )
            nb_lang = str(extracted.get("language", "en"))
            nb_subject = str(extracted.get("subject_area", "interdisciplinary"))
            concepts_extracted += c_ext
            concepts_dedup += c_dedup
            done_cids = set()
            completed_concept_ids_by_page[pkey] = done_cids
            state_db.save_checkpoint(
                str(target.path),
                pkey,
                phash,
                stage="distilled",
                payload={
                    "nb_lang": nb_lang,
                    "nb_subject": nb_subject,
                    "concepts": distilled,
                    "concepts_extracted": c_ext,
                    "concepts_dedup": c_dedup,
                    "completed_concept_ids": [],
                },
            )

        for c in distilled:
            if c["concept_id"] not in done_cids:
                c_copy = dict(c)
                c_copy["_page_key"] = pkey
                c_copy["_page_hash"] = phash
                c_copy["_stroke_count"] = sc
                candidate_concepts.append(c_copy)

    candidate_concepts.sort(key=lambda x: float(x.get("importance_score", 0.5)), reverse=True)
    if max_cards is not None:
        candidate_concepts = candidate_concepts[:max_cards]

    active_today = vault.count_active_cards_released_today()
    daily_limit = cfg.study.max_new_cards_per_day

    for pos, concept in enumerate(candidate_concepts):
        bridge = vault.find_interleaving_bridge(
            embedding=concept["embedding"],
            exclude_notebook_id=concept["notebook_id"],
            exclude_page_id=concept["page_id"],
        )
        use_bridge = bridge is not None and (
            pos % 4 == 3 or (len(candidate_concepts) > 1 and pos == len(candidate_concepts) - 1)
        )
        graphic_engine: str | None = (concept.get("graphic_plan") or {}).get("engine", "none")
        archetype = "semantic_bridge" if use_bridge else concept.get("recommended_archetype", "oral_synthesis")
        if archetype not in ("oral_synthesis", "hypothesis_breaker", "visual_prediction", "semantic_bridge"):
            archetype = "oral_synthesis"
        if archetype == "visual_prediction" and graphic_engine not in ("tikz", "matplotlib"):
            archetype = "oral_synthesis"

        payload = stage_rubric(
            concept=concept,
            archetype=archetype,
            bridge_concept=bridge if use_bridge else None,
            router=router,
        )

        card_id = str(uuid.uuid4())
        card_dir = cfg.paths.vault_dir / "graphics" / "cards" / card_id

        front_svg = front_png = back_svg = back_png = None
        saved_source = ""
        if graphic_engine in ("tikz", "matplotlib"):
            front_code = str(payload.get("front_graphic_code") or "")
            if front_code.strip() and archetype == "visual_prediction":
                front_svg, front_png, _ = compile_card_graphic(
                    front_code, graphic_engine, card_dir, "front", cfg, router
                )
            back_code = str(payload.get("back_graphic_code") or "")
            if back_code.strip():
                back_svg, back_png, saved_source = compile_card_graphic(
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
        stage_persist_card(card_record, vault)
        cards_created += 1
        card_ids.append(card_id)

        pkey = str(concept["_page_key"])
        phash = str(concept["_page_hash"])
        completed_concept_ids_by_page.setdefault(pkey, set()).add(str(concept["concept_id"]))
        existing_cp = state_db.get_checkpoint(str(target.path), pkey, phash)
        if existing_cp is not None:
            cp_data = dict(existing_cp["payload"])
            cp_data["completed_concept_ids"] = sorted(completed_concept_ids_by_page[pkey])
            state_db.save_checkpoint(str(target.path), pkey, phash, stage="persisting", payload=cp_data)

    for _idx, pkey, phash, sc in page_entries:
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
