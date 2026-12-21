"""Source-grounded, atomic, and archetype-gated calibration for flashcard generation."""

from __future__ import annotations

import json
import math
import re
from collections.abc import Callable
from dataclasses import dataclass
from typing import Any

from studio_worker.services.local_engine import (
    hybrid_semantic_similarity,
    parse_document_units,
)

_ALL_ARCHETYPES: tuple[str, ...] = (
    "oral_synthesis",
    "hypothesis_breaker",
    "visual_prediction",
    "semantic_bridge",
)

_BOILERPLATE_LINE_RE = re.compile(
    r"^(?:"
    r"#{1,3}\s+(?:P[áa]gina|Page)\s+\d+$"
    r"|>\s*(?:\*\*\s*Nota\s*:?\s*\*\*\s*)?(?:Nota:\s*)?Se detectaron\s+\d+\s+trazos manuscritos.*$"
    r"|>\s*\[!info\]\s*Cuaderno Kandly Studio.*$"
    r"|>\s*PDF vectorial:.*$"
    r"|Cuaderno:\s+.*$"
    r")$",
    re.IGNORECASE,
)

_CONDITIONAL_MARKER_RE = re.compile(
    r"(?:"
    r"\b(?:si|cuando|entonces|cumple|implica|condici[oó]n|condiciones|hip[oó]tesis|"
    r"teorema|lema|proposici[oó]n|corolario|para todo|if|when|then|implies|iff|"
    r"provided|theorem|lemma|proposition|corollary|hypothesis|hypotheses|for all)\b"
    r"|\\delta_\{"
    r"|\\forall\b"
    r"|\\Rightarrow\b"
    r"|\\iff\b"
    r"|⇒|⇔"
    r")",
    re.IGNORECASE,
)

_MATH_SPAN_RE = re.compile(r"\$\$[\s\S]*?\$\$|\$[^$\n]+\$")
_SVG_BLOCK_RE = re.compile(r"<svg\b[\s\S]*?</svg>", re.IGNORECASE)
_SUPPORT_NOTE_PREFIX_RE = re.compile(
    r"^(?:>\s*)?(?:\*\*\s*)?(?:nota de apoyo|support note)\s*(?:\([^)]*\))?\s*:?\s*(?:\*\*\s*)?",
    re.IGNORECASE,
)


@dataclass(slots=True)
class ContentBudget:
    """Density-calibrated card budget and real-material flags for a study source."""

    word_count: int
    unit_count: int
    has_visual: bool
    has_conditional: bool
    effective_max_cards: int
    is_empty_source: bool


def _strip_frontmatter(raw: str) -> str:
    lines = raw.replace("\r\n", "\n").splitlines()
    if lines and lines[0].strip() == "---":
        idx = 1
        while idx < len(lines) and lines[idx].strip() != "---":
            idx += 1
        if idx < len(lines):
            return "\n".join(lines[idx + 1 :])
    return "\n".join(lines)


def _strip_boilerplate_and_headings(corpus: str) -> str:
    no_fm = _strip_frontmatter(corpus)
    no_svg = _SVG_BLOCK_RE.sub(" ", no_fm)
    kept_lines: list[str] = []
    for line in no_svg.splitlines():
        stripped = line.strip()
        if not stripped or stripped in ("---", "***"):
            continue
        if _BOILERPLATE_LINE_RE.match(stripped):
            continue
        kept_lines.append(stripped)
    return "\n".join(kept_lines)


def compute_content_budget(
    corpus: str,
    requested_max: int,
    *,
    has_explicit_visual: bool = False,
) -> ContentBudget:
    """Compute a proportional flashcard cap and real-material archetype gates."""
    has_svg = "<svg" in corpus.lower()
    has_visual = has_explicit_visual or has_svg

    cleaned = _strip_boilerplate_and_headings(corpus)
    units = parse_document_units(cleaned) if cleaned.strip() else []
    unit_count = len(units)

    math_count = len(_MATH_SPAN_RE.findall(cleaned))
    text_only = _MATH_SPAN_RE.sub(" ", cleaned)
    # Strip markdown heading hashes and punctuation before counting words
    text_only = re.sub(r"[#>*_`|]+", " ", text_only)
    text_words = [w for w in re.findall(r"[A-Za-zÁÉÍÓÚáéíóúÑñÜü0-9]+", text_only) if w]
    # Treat each formula span as ~3 word-equivalents so terse formula notes stay valid.
    word_count = len(text_words) + (math_count * 3)

    is_empty_source = word_count < 4 and unit_count == 0 and not has_visual
    has_conditional = any(u.kind in ("conditional", "callout") for u in units) or bool(
        _CONDITIONAL_MARKER_RE.search(cleaned)
    )

    safe_req = max(1, int(requested_max))
    if is_empty_source:
        effective_max = 0
    elif word_count <= 45 and unit_count <= 2:
        effective_max = min(safe_req, 2)
    elif word_count <= 120 and unit_count <= 4:
        effective_max = min(safe_req, 3)
    elif word_count <= 260 or unit_count <= 6:
        effective_max = min(safe_req, 4)
    else:
        effective_max = safe_req

    return ContentBudget(
        word_count=word_count,
        unit_count=unit_count,
        has_visual=has_visual,
        has_conditional=has_conditional,
        effective_max_cards=effective_max,
        is_empty_source=is_empty_source,
    )


def select_allowed_archetypes(
    *,
    has_visual: bool,
    has_conditional: bool,
    bridge_candidate: dict[str, Any] | None,
) -> list[str]:
    """Return only archetypes genuinely supported by the source material."""
    allowed = ["oral_synthesis"]
    if has_conditional:
        allowed.append("hypothesis_breaker")
    if has_visual:
        allowed.append("visual_prediction")
    if bridge_candidate is not None:
        allowed.append("semantic_bridge")
    return allowed


def _vec_cosine(a: list[float], b: list[float]) -> float:
    if not a or not b or len(a) != len(b):
        return 0.0
    dot = sum(x * y for x, y in zip(a, b, strict=False))
    na = math.sqrt(sum(x * x for x in a))
    nb = math.sqrt(sum(y * y for y in b))
    if na <= 1e-12 or nb <= 1e-12:
        return 0.0
    return dot / (na * nb)


def _safe_embed(
    embed_fn: Callable[[list[str]], list[list[float]]] | None,
    texts: list[str],
) -> list[list[float]]:
    if embed_fn is None or not texts:
        return []
    try:
        vecs = embed_fn(texts)
        return [[float(x) for x in v] for v in vecs] if len(vecs) == len(texts) else []
    except Exception:
        return []


def find_real_bridge_candidate(
    corpus: str,
    notebook_id: str,
    existing_concepts: list[dict[str, Any]],
    *,
    embed_fn: Callable[[list[str]], list[list[float]]] | None = None,
) -> dict[str, Any] | None:
    """Find a genuine related concept from a DIFFERENT notebook for semantic_bridge."""
    anchor_blob = _strip_boilerplate_and_headings(corpus).strip()
    if not anchor_blob:
        return None

    others = [
        c
        for c in existing_concepts
        if str(c.get("notebook_id") or "").strip()
        and str(c.get("notebook_id")) != str(notebook_id)
        and str(c.get("title") or "").strip()
        and str(c.get("summary_latex") or "").strip()
    ]
    if not others:
        return None

    best_other: dict[str, Any] | None = None
    best_sim = 0.0

    anchor_vecs = _safe_embed(embed_fn, [anchor_blob[:1500]])
    anchor_vec = anchor_vecs[0] if anchor_vecs else []
    if anchor_vec:
        cand_vecs: list[list[float]] = [[] for _ in others]
        missing_idx: list[int] = []
        missing_txt: list[str] = []
        for idx, oc in enumerate(others):
            raw_emb = oc.get("embedding_json")
            parsed: list[float] = []
            if isinstance(raw_emb, list) and len(raw_emb) == len(anchor_vec):
                parsed = [float(x) for x in raw_emb]
            elif isinstance(raw_emb, str) and raw_emb.strip():
                try:
                    loaded = json.loads(raw_emb)
                    if isinstance(loaded, list) and len(loaded) == len(anchor_vec):
                        parsed = [float(x) for x in loaded]
                except Exception:
                    parsed = []
            if parsed:
                cand_vecs[idx] = parsed
            else:
                missing_idx.append(idx)
                missing_txt.append(
                    f"{oc.get('title', '')} {oc.get('summary_latex', '')}".strip()
                )
        if missing_txt:
            computed = _safe_embed(embed_fn, missing_txt)
            for idx, vec in zip(missing_idx, computed, strict=False):
                cand_vecs[idx] = vec

        min_emb = 0.86 if len(anchor_vec) >= 128 else 0.55
        max_emb = 0.915 if len(anchor_vec) >= 128 else 0.90
        for idx, oc in enumerate(others):
            c_vec = cand_vecs[idx]
            if not c_vec or len(c_vec) != len(anchor_vec):
                continue
            sim = _vec_cosine(anchor_vec, c_vec)
            if min_emb <= sim <= max_emb and sim > best_sim:
                best_sim = sim
                best_other = oc

    if best_other is None:
        for oc in others:
            sim = hybrid_semantic_similarity(
                anchor_blob,
                f"{oc.get('title', '')} {oc.get('summary_latex', '')}",
            )
            if 0.22 <= sim <= 0.72 and sim > best_sim:
                best_sim = sim
                best_other = oc

    if best_other is None:
        return None

    return {
        "id": str(best_other.get("id") or ""),
        "title": str(best_other.get("title") or "").strip(),
        "summary_latex": str(best_other.get("summary_latex") or "").strip(),
        "notebook_title": str(best_other.get("notebook_title") or "").strip(),
    }


def _clean_support_note(raw: str, max_chars: int = 260) -> str:
    text = (raw or "").strip()
    if not text:
        return ""
    text = re.sub(r"^\s*>\s*", "", text)
    text = _SUPPORT_NOTE_PREFIX_RE.sub("", text).strip()
    text = text.replace("**", "").strip()
    text = re.sub(r"\s+", " ", text)
    if len(text) > max_chars:
        cut = text[:max_chars].rsplit(".", 1)[0].strip()
        text = f"{cut}." if len(cut) >= 40 else f"{text[:max_chars].rstrip()}…"
    return text


def format_synthesis_with_support_note(
    core_synthesis: str,
    support_note: str,
    language: str,
) -> str:
    """Append an optional plain-label support note without Markdown bold markers."""
    core = (core_synthesis or "").strip()
    clean_note = _clean_support_note(support_note)
    if not clean_note:
        return core
    low_core = core.lower()
    if "nota de apoyo:" in low_core or "support note:" in low_core:
        return core
    label = "Support note:" if language == "en" else "Nota de apoyo:"
    if not core:
        return f"{label} {clean_note}"
    return f"{core}\n\n{label} {clean_note}"


def build_grounded_flashcard_prompts(
    *,
    subject_area: str,
    notebook_title: str,
    corpus: str,
    language: str,
    max_cards: int,
    allowed_archetypes: list[str],
    existing_titles: list[str] | None = None,
    bridge_candidate: dict[str, Any] | None = None,
) -> tuple[str, str]:
    """Build strict source-grounded, atomic flashcard generation prompts."""
    lang_label = "academic English" if language == "en" else "academic Spanish"
    valid_archetypes = [a for a in allowed_archetypes if a in _ALL_ARCHETYPES] or [
        "oral_synthesis"
    ]
    archetypes_enum = "|".join(valid_archetypes)
    archetype_rules: list[str] = [
        '- "oral_synthesis": direct recall or concise explanation of one definition, property, or formula explicitly written in the note.'
    ]
    if "hypothesis_breaker" in valid_archetypes:
        archetype_rules.append(
            '- "hypothesis_breaker": test breaking ONLY a condition/hypothesis explicitly stated in the note.'
        )
    if "visual_prediction" in valid_archetypes:
        archetype_rules.append(
            '- "visual_prediction": ONLY reference the actual diagram/figure present in the note.'
        )
    if "semantic_bridge" in valid_archetypes and bridge_candidate is not None:
        archetype_rules.append(
            '- "semantic_bridge": AT MOST 1 card connecting this note ONLY to the explicitly provided BRIDGE CONCEPT below.'
        )

    existing_block = ""
    clean_existing = [t.strip() for t in (existing_titles or []) if t.strip()]
    if clean_existing:
        listed = "\n".join(f"- {t}" for t in clean_existing[:40])
        existing_block = (
            "\n\nALREADY-COVERED CONCEPTS (DO NOT duplicate or paraphrase; "
            f"return fewer cards or [] if already covered):\n{listed}"
        )

    bridge_block = ""
    if "semantic_bridge" in valid_archetypes and bridge_candidate is not None:
        bridge_block = (
            "\n\nBRIDGE CONCEPT (from another notebook — use ONLY if making 1 semantic_bridge card):\n"
            f"- Notebook: {bridge_candidate.get('notebook_title', '')}\n"
            f"- Title: {bridge_candidate.get('title', '')}\n"
            f"- Summary: {bridge_candidate.get('summary_latex', '')}"
        )

    system_prompt = (
        f"You are Kandly's pedagogical architect for {subject_area or 'STEM'}.\n"
        f"Write ALL fields strictly in {lang_label}.\n\n"
        "NON-NEGOTIABLE GROUNDING & ATOMICITY RULES:\n"
        "1. STRICT SOURCE GROUNDING (FRONT & RUBRIC): `title`, `prompt_latex`, core `formal_synthesis_latex`, "
        "and EVERY item in `atomic_rubric.propositions` MUST come strictly from facts, symbols, definitions, "
        "and conditions explicitly written in the student's note. Preserve the student's exact notation. "
        "DO NOT invent, extrapolate, or test unmentioned theorems, equivalent matrix identities, proofs, "
        "classifications, or external examples.\n"
        "2. OPTIONAL SUPPORT NOTE (BACK ONLY): You may include an optional `support_note` string (at most 1-2 short "
        "sentences of gentle intuition or helpful context, or \"\" if unnecessary). Do NOT put Markdown bold (`**`), "
        "and NEVER test or reference `support_note` inside `atomic_rubric`.\n"
        "3. ATOMIC & DIRECT (1 IDEA PER CARD): Each card must test ONE focused idea answerable in 15-45 seconds. "
        "`prompt_latex` must be 1-2 short, natural sentences — NO multi-part `(1)...(2)...(3)...` or `(i)...(ii)...(iii)...` "
        "lists and NO pompous exam phrasing. Core `formal_synthesis_latex` must be 2-4 concise lines.\n"
        f"4. PROPORTIONAL COUNT: Return ONLY as many cards as the note genuinely supports, up to {max_cards} max "
        "(for a short 1-2 sentence note, 1-2 atomic cards is ideal; return [] if everything is already covered). "
        "NEVER pad to hit the maximum.\n"
        f"5. ALLOWED ARCHETYPES ONLY ({archetypes_enum}):\n"
        + "\n".join(archetype_rules)
        + "\n6. RUBRIC: Provide 1 to 3 concrete, verifiable propositions grounded 100% in the note; weights sum to 1.0.\n"
        "7. DISCIPLINARY TITLES: Short, precise concept titles without generic meta-labels ('Repaso', 'Pregunta 1').\n\n"
        "Return ONLY valid JSON (escape LaTeX backslashes as \\\\):\n"
        '{"concept_title":"...","summary_latex":"...",'
        f'"cards":[{{"title":"...","archetype":"{archetypes_enum}",'
        '"prompt_latex":"...","formal_synthesis_latex":"...","support_note":"...",'
        '"glossary_terms":["..."],'
        '"atomic_rubric":{"propositions":[{"id":"p1","statement":"...","required":true,"weight":1.0}],'
        '"common_misconception":"..."}}]}'
    )

    user_prompt = (
        f"Notebook: {notebook_title}\n"
        f"Maximum allowed cards: {max_cards}\n"
        f"Allowed archetypes: {', '.join(valid_archetypes)}"
        f"{existing_block}"
        f"{bridge_block}\n\n"
        f"Student note:\n{corpus[:8000]}"
    )
    return system_prompt, user_prompt


def _sanitize_rubric(raw_rubric: Any) -> dict[str, Any]:
    rubric_in = raw_rubric if isinstance(raw_rubric, dict) else {}
    raw_props = list(rubric_in.get("propositions") or [])
    cleaned_props: list[dict[str, Any]] = []
    for idx, p in enumerate(raw_props[:3]):
        if not isinstance(p, dict):
            continue
        stmt = str(p.get("statement") or "").strip()
        if not stmt:
            continue
        raw_w = p.get("weight", 1.0)
        try:
            weight = max(0.05, float(raw_w))
        except (TypeError, ValueError):
            weight = 1.0
        cleaned_props.append(
            {
                "id": str(p.get("id") or f"p{idx + 1}").strip(),
                "statement": stmt,
                "required": bool(p.get("required", idx == 0)),
                "weight": weight,
            }
        )

    if cleaned_props:
        if not any(bool(p["required"]) for p in cleaned_props):
            cleaned_props[0]["required"] = True
        total_w = sum(float(p["weight"]) for p in cleaned_props)
        if total_w > 0:
            running = 0.0
            for idx, p in enumerate(cleaned_props):
                if idx == len(cleaned_props) - 1:
                    p["weight"] = round(max(0.0, 1.0 - running), 2)
                else:
                    w = round(float(p["weight"]) / total_w, 2)
                    p["weight"] = w
                    running += w

    misconception = str(rubric_in.get("common_misconception") or "").strip()
    return {"propositions": cleaned_props, "common_misconception": misconception}


def sanitize_generated_cards(
    raw_cards: list[dict[str, Any]],
    *,
    allowed_archetypes: list[str],
    max_cards: int,
    language: str,
    existing_cards: list[dict[str, Any]] | None = None,
    bridge_candidate: dict[str, Any] | None = None,
    fallback_title: str = "",
    fallback_summary: str = "",
) -> tuple[list[dict[str, Any]], int]:
    """Clamp archetypes, merge support notes, normalize rubrics, and deduplicate cards."""
    if max_cards <= 0:
        return [], 0

    valid_archetypes = set(allowed_archetypes) or {"oral_synthesis"}
    existing_pool: list[tuple[str, str]] = []
    for ex in existing_cards or []:
        ex_title = str(ex.get("title") or "").strip().lower()
        ex_blob = f"{ex.get('title') or ''} {ex.get('prompt_latex') or ''}".strip()
        existing_pool.append((ex_title, ex_blob))

    accepted: list[dict[str, Any]] = []
    skipped_duplicates = 0
    used_bridge = False

    for rc in raw_cards:
        if len(accepted) >= max_cards:
            break
        if not isinstance(rc, dict):
            continue

        title = str(rc.get("title") or fallback_title).strip()
        prompt = str(rc.get("prompt_latex") or "").strip()
        core_synth = str(rc.get("formal_synthesis_latex") or fallback_summary).strip()
        if not title or not prompt:
            continue

        archetype = str(rc.get("archetype") or "oral_synthesis").strip()
        if archetype not in valid_archetypes:
            archetype = "oral_synthesis"

        bridge_concept_id: str | None = None
        if archetype == "semantic_bridge":
            if bridge_candidate is not None and not used_bridge:
                raw_bid = str(bridge_candidate.get("id") or "").strip()
                bridge_concept_id = raw_bid or None
                used_bridge = True
            else:
                archetype = "oral_synthesis"

        c_title_low = title.lower()
        c_blob = f"{title} {prompt}"
        is_dup = False
        for ex_title, ex_blob in existing_pool:
            if ex_title and c_title_low == ex_title:
                is_dup = True
                break
            if ex_blob and hybrid_semantic_similarity(c_blob, ex_blob) >= 0.72:
                is_dup = True
                break
        if is_dup:
            skipped_duplicates += 1
            continue

        support_note = str(rc.get("support_note") or "")
        merged_synthesis = format_synthesis_with_support_note(
            core_synth, support_note, language
        )
        rubric = _sanitize_rubric(rc.get("atomic_rubric"))
        glossary = [
            str(g).strip() for g in (rc.get("glossary_terms") or []) if str(g).strip()
        ]

        card = dict(rc)
        card.update(
            {
                "title": title,
                "archetype": archetype,
                "bridge_concept_id": bridge_concept_id,
                "prompt_latex": prompt,
                "formal_synthesis_latex": merged_synthesis,
                "atomic_rubric": rubric,
                "glossary_terms": glossary,
            }
        )
        card.pop("support_note", None)
        accepted.append(card)
        existing_pool.append((c_title_low, c_blob))

    return accepted, skipped_duplicates
