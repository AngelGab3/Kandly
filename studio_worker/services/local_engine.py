"""Pure-algorithmic local engine for STEM note structuring and multi-archetype flashcard distillation."""

from __future__ import annotations

import json
import math
import re
import unicodedata
from collections.abc import Callable
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

import numpy as np

_STOPWORDS: frozenset[str] = frozenset(
    {
        # Spanish
        "a", "al", "algo", "algunas", "algunos", "ante", "antes", "asi", "aun",
        "bajo", "bien", "cada", "casi", "como", "con", "contra", "cual", "cuando",
        "de", "del", "desde", "donde", "dos", "el", "ella", "ellas", "ellos",
        "en", "entre", "era", "es", "esa", "esas", "ese", "eso", "esos", "esta",
        "estan", "estas", "este", "esto", "estos", "fue", "ha", "han", "hasta",
        "hay", "la", "las", "le", "les", "lo", "los", "mas", "me", "mi", "mismo",
        "muy", "ni", "no", "nos", "nuestra", "nuestro", "o", "otra", "otro",
        "para", "pero", "por", "porque", "puede", "que", "quien", "se", "sea",
        "segun", "ser", "si", "sin", "sobre", "solo", "son", "su", "sus", "tal",
        "tambien", "tan", "tanto", "te", "tiene", "tienen", "todo", "todos",
        "tras", "tu", "un", "una", "unas", "uno", "unos", "ya", "y",
        # English
        "about", "above", "after", "all", "also", "am", "an", "and", "any",
        "are", "as", "at", "be", "been", "before", "being", "below", "between",
        "both", "but", "by", "can", "could", "did", "do", "does", "doing",
        "down", "during", "each", "few", "for", "from", "further", "had", "has",
        "have", "having", "he", "her", "here", "hers", "him", "his", "how",
        "if", "in", "into", "is", "it", "its", "itself", "just", "may",
        "more", "most", "my", "nor", "not", "now", "of", "off", "on",
        "once", "only", "or", "other", "our", "out", "over", "own", "same",
        "she", "should", "so", "some", "such", "than", "that", "the", "their",
        "them", "then", "there", "these", "they", "this", "those", "through",
        "to", "too", "under", "until", "up", "very", "was", "we", "were",
        "what", "when", "where", "which", "while", "who", "whom", "why", "will",
        "with", "would", "you", "your",
        # Boilerplate
        "pagina", "page", "nota", "cuaderno", "notebook", "apunte", "apuntes",
        "resumen", "summary", "estudio", "study",
    }
)

_LATEX_SYMBOL_REPLACEMENTS: tuple[tuple[str, str], ...] = (
    ("α", r"\alpha"),
    ("β", r"\beta"),
    ("γ", r"\gamma"),
    ("δ", r"\delta"),
    ("ε", r"\varepsilon"),
    ("ζ", r"\zeta"),
    ("η", r"\eta"),
    ("θ", r"\theta"),
    ("κ", r"\kappa"),
    ("λ", r"\lambda"),
    ("μ", r"\mu"),
    ("ν", r"\nu"),
    ("ξ", r"\xi"),
    ("π", r"\pi"),
    ("ρ", r"\rho"),
    ("σ", r"\sigma"),
    ("τ", r"\tau"),
    ("φ", r"\phi"),
    ("χ", r"\chi"),
    ("ψ", r"\psi"),
    ("ω", r"\omega"),
    ("Γ", r"\Gamma"),
    ("Δ", r"\Delta"),
    ("Θ", r"\Theta"),
    ("Λ", r"\Lambda"),
    ("Ξ", r"\Xi"),
    ("Π", r"\Pi"),
    ("Σ", r"\Sigma"),
    ("Φ", r"\Phi"),
    ("Ψ", r"\Psi"),
    ("Ω", r"\Omega"),
    ("≤", r" \leq "),
    ("≥", r" \geq "),
    ("≠", r" \neq "),
    ("≈", r" \approx "),
    ("±", r" \pm "),
    ("×", r" \times "),
    ("·", r" \cdot "),
    ("∞", r"\infty"),
    ("→", r" \to "),
    ("⇒", r" \Rightarrow "),
    ("⇔", r" \Leftrightarrow "),
    ("∈", r" \in "),
    ("∉", r" \notin "),
    ("⊂", r" \subset "),
    ("⊆", r" \subseteq "),
    ("∀", r"\forall "),
    ("∃", r"\exists "),
    ("∂", r"\partial "),
    ("∇", r"\nabla "),
    ("∫", r"\int "),
    ("∑", r"\sum "),
)

_CALLOUT_PREFIX_RE = re.compile(
    r"^(Definici[oó]n|Definition|Def\.|Teorema|Theorem|Thm\.|Lema|Lemma|"
    r"Proposici[oó]n|Proposition|Corolario|Corollary|Demostraci[oó]n|Prueba|Proof|"
    r"Ejemplo|Example|Ej\.|Axioma|Axiom|Propiedad|Property|Observaci[oó]n|Remark|Nota)"
    r"(?:\s+(\([^)]+\)|[0-9]+(?:\.[0-9]+)*))?\s*[:—-]\s+(.+)$",
    re.IGNORECASE,
)


@dataclass(slots=True)
class LocalStudyUnit:
    kind: str  # callout | equation | svg_diagram | bullet_group | conditional | definition | paragraph
    section_title: str
    content: str
    label: str = ""
    context_text: str = ""
    labels: list[str] = field(default_factory=list)
    items: list[str] = field(default_factory=list)


def _strip_accents(text: str) -> str:
    nfkd = unicodedata.normalize("NFKD", text.lower())
    return "".join(ch for ch in nfkd if not unicodedata.combining(ch))


def _tokenize(raw: str) -> list[str]:
    no_svg = re.sub(r"<svg[\s\S]*?</svg>", " ", raw, flags=re.IGNORECASE)
    no_tex = re.sub(r"\\[a-zA-Z]+", " ", no_svg)
    cleaned = re.sub(r"[^a-z0-9\s]", " ", _strip_accents(no_tex))
    return [t for t in cleaned.split() if len(t) >= 3 and t not in _STOPWORDS]


def _char3gram_counts(raw: str) -> dict[str, float]:
    no_svg = re.sub(r"<svg[\s\S]*?</svg>", " ", raw, flags=re.IGNORECASE)
    norm = re.sub(r"\s+", " ", re.sub(r"[^a-z0-9\s]", " ", _strip_accents(no_svg))).strip()
    if len(norm) < 3:
        return {}
    counts: dict[str, float] = {}
    for i in range(len(norm) - 2):
        gram = norm[i : i + 3]
        if len(gram.strip()) < 2:
            continue
        counts[gram] = counts.get(gram, 0.0) + 1.0
    return counts


def hybrid_semantic_similarity(text_a: str, text_b: str) -> float:
    """Compute hybrid token Jaccard + char 3-gram cosine similarity in [0.0, 1.0]."""
    toks_a = set(_tokenize(text_a))
    toks_b = set(_tokenize(text_b))
    token_sim = 0.0
    if toks_a and toks_b:
        union_n = len(toks_a | toks_b)
        token_sim = len(toks_a & toks_b) / union_n if union_n else 0.0

    grams_a = _char3gram_counts(text_a)
    grams_b = _char3gram_counts(text_b)
    gram_sim = 0.0
    if grams_a and grams_b:
        vocab = list(set(grams_a.keys()) | set(grams_b.keys()))
        va = np.array([grams_a.get(k, 0.0) for k in vocab], dtype=np.float32)
        vb = np.array([grams_b.get(k, 0.0) for k in vocab], dtype=np.float32)
        na = float(np.linalg.norm(va))
        nb = float(np.linalg.norm(vb))
        if na > 0.0 and nb > 0.0:
            gram_sim = float(np.dot(va, vb) / (na * nb))

    return float(max(0.0, min(1.0, 0.55 * token_sim + 0.45 * gram_sim)))


def extract_glossary_terms(text: str, *, max_terms: int = 6) -> list[str]:
    """Extract top domain terms and key LaTeX macros from STEM text."""
    scores: dict[str, float] = {}
    display: dict[str, str] = {}
    for m in re.finditer(r"[A-Za-zÁÉÍÓÚáéíóúÑñ]{3,}(?:-[A-Za-zÁÉÍÓÚáéíóúÑñ]{2,})?", text):
        raw_word = m.group(0)
        key = _strip_accents(raw_word)
        if key in _STOPWORDS or len(key) < 3:
            continue
        is_proper = bool(re.match(r"^[A-ZÁÉÍÓÚÑ]", raw_word))
        w = (1.4 if is_proper else 1.0) + min(len(key), 14) * 0.05
        scores[key] = scores.get(key, 0.0) + w
        display.setdefault(key, raw_word)

    tex_symbols: list[str] = []
    for m in re.finditer(
        r"\\(?:frac|int|sum|nabla|partial|ket|bra|Delta|omega|psi|phi|theta|lambda)\b",
        text,
    ):
        sym = m.group(0)
        if sym not in tex_symbols:
            tex_symbols.append(sym)

    ranked = sorted(scores.items(), key=lambda kv: kv[1], reverse=True)
    out = [display[k] for k, _ in ranked[:max_terms]]
    for sym in tex_symbols:
        if len(out) >= max_terms:
            break
        out.append(sym)
    return out


def normalize_math_text(raw: str, *, for_latex_block: bool = False) -> str:
    """Normalize common OCR quirks, Greek symbols, fractions, and Dirac notation."""
    s = re.sub(r"\s+", " ", raw.strip())
    if not s:
        return ""

    s = re.sub(r"^[×✕]\s*(?=(?:si|Si|es|Es|en|En|y|Y|o|O)\b)", "x ", s)
    if "=" in s:
        s = re.sub(
            r"=\s*([a-zA-Z]?)\s*([xXzZnN])\s*t\s*([a-zA-Z0-9]+)\b",
            r"= \1\2 + \3",
            s,
        )
        s = re.sub(r"=\s*([a-zA-Z])t([a-zA-Z0-9])\b", r"= \1 + \2", s)
        s = re.sub(r"=\s*([a-zA-Z])\s+t\s+([a-zA-Z0-9]+)\b", r"= \1 + \2", s)
        if len(s.split()) <= 8 and len(s) <= 56:
            s = re.sub(r"\s*=\s*", " = ", s)
            s = re.sub(r"\s*\+\s*", " + ", s)
            s = re.sub(r"\s+", " ", s).strip()

    if for_latex_block:
        def _repl_deriv(m: re.Match[str]) -> str:
            num_p = r"\Delta " if m.group(1) == "Δ" else "d"
            den_p = r"\Delta " if m.group(3) == "Δ" else "d"
            return f"\\frac{{{num_p}{m.group(2)}}}{{{den_p}{m.group(4)}}}"

        s = re.sub(r"(Δ|d)\s*([a-zA-Z])\s*/\s*(Δ|d)\s*([a-zA-Z])\b", _repl_deriv, s)
        s = re.sub(
            r"∂\s*([a-zA-Zα-ωΑ-Ω]*)\s*/\s*∂\s*([a-zA-Zα-ωΑ-Ω]+)\b",
            lambda m: (
                f"\\frac{{\\partial {m.group(1)}}}{{\\partial {m.group(2)}}}"
                if m.group(1)
                else f"\\frac{{\\partial}}{{\\partial {m.group(2)}}}"
            ),
            s,
        )
        s = re.sub(r"\(([^()]+)\)\s*/\s*\(([^()]+)\)", r"\\frac{\1}{\2}", s)
        s = re.sub(r"√\(([^()]+)\)", r"\\sqrt{\1}", s)
        s = re.sub(r"√([a-zA-Z0-9]+)", r"\\sqrt{\1}", s)
        s = re.sub(r"\|([a-zA-Zα-ωΑ-Ω0-9_\\]+)>", r"\\ket{\1}", s)
        s = re.sub(r"<([a-zA-Zα-ωΑ-Ω0-9_\\]+)\|", r"\\bra{\1}", s)

        for src, dst in _LATEX_SYMBOL_REPLACEMENTS:
            s = s.replace(src, dst)
        s = re.sub(r"\s+", " ", s).strip()

    return s


def _looks_like_standalone_equation(text: str) -> bool:
    t = text.strip()
    if len(t) > 64 or "?" in t:
        return False
    has_op = any(
        tok in t
        for tok in (
            "=", "∫", "∑", "^", "≤", "≥", "≠", "≈", "⇒", "⇔",
            "∇", "∂", r"\frac", r"\int", r"\sum", r"\ket", r"\bra",
        )
    )
    return has_op and len(t.split()) <= 8


def _format_academic_callout(paragraph: str) -> str | None:
    trimmed = paragraph.strip()
    if not trimmed or trimmed.startswith(">"):
        return None
    m = _CALLOUT_PREFIX_RE.match(trimmed)
    if m is None:
        return None
    raw_kind = m.group(1).lower()
    qualifier = (m.group(2) or "").strip()
    body = m.group(3).strip()
    if not body:
        return None

    if raw_kind.startswith("def"):
        canonical = "Definition" if raw_kind == "definition" else "Definición"
    elif raw_kind.startswith(("teo", "theo", "thm")):
        canonical = "Theorem" if "h" in raw_kind else "Teorema"
    elif raw_kind.startswith("lem"):
        canonical = "Lemma" if raw_kind == "lemma" else "Lema"
    elif raw_kind.startswith("prop") and not raw_kind.startswith("propied"):
        canonical = "Proposition" if raw_kind == "proposition" else "Proposición"
    elif raw_kind.startswith("cor"):
        canonical = "Corollary" if raw_kind == "corollary" else "Corolario"
    elif raw_kind.startswith(("demo", "prue")):
        canonical = "Demostración"
    elif raw_kind == "proof":
        canonical = "Proof"
    elif raw_kind.startswith("ej"):
        canonical = "Ejemplo"
    elif raw_kind == "example":
        canonical = "Example"
    elif raw_kind.startswith("ax"):
        canonical = "Axiom" if raw_kind == "axiom" else "Axioma"
    elif raw_kind.startswith("propied") or raw_kind == "property":
        canonical = "Property" if raw_kind == "property" else "Propiedad"
    elif raw_kind.startswith("obs"):
        canonical = "Observación"
    elif raw_kind == "remark":
        canonical = "Remark"
    else:
        canonical = "Nota"

    header = f"{canonical} {qualifier}".strip()
    return f"> **{header}:** {body}"


def structure_notes_locally(
    title: str,
    raw_markdown: str,
    *,
    language: str = "es",
    mode: str = "faithful_clean",
) -> str:
    """Restructure raw OCR/notes into editorial Markdown+LaTeX without external LLMs."""
    lines = raw_markdown.replace("\r\n", "\n").splitlines()
    out_blocks: list[str] = [f"# {title}"]
    seen_title_heading = False
    in_display_math = False
    in_svg = False
    svg_buf: list[str] = []
    math_buf: list[str] = []
    para_buf: list[str] = []
    extracted_eqs: list[str] = []

    def flush_para() -> None:
        if not para_buf:
            return
        joined = " ".join(para_buf).strip()
        para_buf.clear()
        if not joined:
            return
        callout = _format_academic_callout(joined)
        if callout is not None:
            out_blocks.append(callout)
            return
        norm = normalize_math_text(joined, for_latex_block=False)
        if _looks_like_standalone_equation(norm):
            tex = normalize_math_text(norm, for_latex_block=True)
            extracted_eqs.append(tex)
            out_blocks.append(f"$$\n{tex}\n$$")
        else:
            out_blocks.append(norm)

    for raw in lines:
        trimmed = raw.strip()
        if in_svg:
            svg_buf.append(raw)
            if "</svg>" in trimmed.lower():
                out_blocks.append("\n".join(svg_buf))
                svg_buf.clear()
                in_svg = False
            continue

        if trimmed.lower().startswith("<svg"):
            flush_para()
            if "</svg>" in trimmed.lower():
                out_blocks.append(raw)
            else:
                in_svg = True
                svg_buf = [raw]
            continue

        if in_display_math:
            if trimmed.endswith("$$"):
                before = trimmed[:-2].strip()
                if before:
                    math_buf.append(before)
                eq_body = normalize_math_text(" ".join(math_buf), for_latex_block=True)
                math_buf.clear()
                in_display_math = False
                if eq_body:
                    extracted_eqs.append(eq_body)
                    out_blocks.append(f"$$\n{eq_body}\n$$")
            else:
                if trimmed:
                    math_buf.append(trimmed)
            continue

        if trimmed.startswith("$$"):
            flush_para()
            if len(trimmed) > 4 and trimmed.endswith("$$"):
                eq_body = normalize_math_text(trimmed[2:-2].strip(), for_latex_block=True)
                if eq_body:
                    extracted_eqs.append(eq_body)
                    out_blocks.append(f"$$\n{eq_body}\n$$")
            else:
                in_display_math = True
                rest = trimmed[2:].strip()
                math_buf = [rest] if rest else []
            continue

        if not trimmed:
            flush_para()
            continue

        if trimmed.startswith("#"):
            flush_para()
            heading_txt = trimmed.lstrip("#").strip()
            if not seen_title_heading and _strip_accents(heading_txt) == _strip_accents(title):
                seen_title_heading = True
                continue
            out_blocks.append(trimmed)
            continue

        if trimmed.startswith(">"):
            flush_para()
            out_blocks.append(trimmed)
            continue

        if re.match(r"^(?:[-*]|\d+\.)\s+", trimmed):
            flush_para()
            out_blocks.append(raw.rstrip())
            continue

        if _looks_like_standalone_equation(trimmed):
            flush_para()
            tex = normalize_math_text(trimmed, for_latex_block=True)
            extracted_eqs.append(tex)
            out_blocks.append(f"$$\n{tex}\n$$")
            continue

        para_buf.append(trimmed)

    flush_para()

    if mode == "enriched_study":
        body_text = "\n\n".join(out_blocks[1:])
        terms = extract_glossary_terms(body_text, max_terms=6)
        if terms or extracted_eqs:
            is_en = language == "en"
            note_label = "Support note" if is_en else "Nota de apoyo"
            parts: list[str] = []
            if terms:
                prefix = "Key terms" if is_en else "Términos clave"
                parts.append(f"{prefix}: {', '.join(terms)}.")
            if extracted_eqs:
                eq_prefix = "Core formulas" if is_en else "Ecuaciones centrales"
                parts.append(f"{eq_prefix}: " + "; ".join(f"${eq}$" for eq in extracted_eqs[:3]) + ".")
            out_blocks.append(f"> **{note_label}:** " + " ".join(parts))

    return "\n\n".join(out_blocks).strip() + "\n"


def _extract_svg_labels(svg: str) -> list[str]:
    labels: list[str] = []
    for m in re.finditer(r"<text\b[^>]*>([\s\S]*?)</text>", svg, flags=re.IGNORECASE):
        plain = re.sub(r"<[^>]+>", "", m.group(1)).strip()
        if plain and plain not in labels:
            labels.append(plain)
    return labels


def occlude_svg_labels(svg: str, *, max_hidden: int = 2) -> tuple[str, str, list[str]]:
    """Hide 1-2 informative `<text>` labels with `[1?]`, `[2?]` for visual_prediction cards."""
    tag_re = re.compile(r"<text\b([^>]*)>([\s\S]*?)</text>", flags=re.IGNORECASE)
    matches = list(tag_re.finditer(svg))
    if not matches:
        return svg, svg, []

    scored: list[tuple[int, str, float]] = []
    for idx, m in enumerate(matches):
        plain = re.sub(r"<[^>]+>", "", m.group(2)).strip()
        if not plain or plain.startswith("["):
            continue
        score = float(len(plain))
        if any(op in plain for op in ("=", "^", "/")):
            score += 12.0
        if len(plain) == 1 and not re.match(r"[a-zA-Z0-9]", plain):
            score -= 10.0
        scored.append((idx, plain, score))

    if not scored:
        return svg, svg, []

    scored.sort(key=lambda item: item[2], reverse=True)
    chosen_indices: dict[int, int] = {}
    hidden_labels: list[str] = []
    for idx, plain, _ in scored[:max_hidden]:
        hidden_labels.append(plain)
        chosen_indices[idx] = len(hidden_labels)

    cur_idx = 0

    def _replace(m: re.Match[str]) -> str:
        nonlocal cur_idx
        slot = chosen_indices.get(cur_idx)
        cur_idx += 1
        if slot is None:
            return m.group(0)
        attrs = m.group(1) or ""
        if re.search(r'\bfill="[^"]*"', attrs):
            attrs = re.sub(r'\bfill="[^"]*"', 'fill="#C86D3B"', attrs, count=1)
        else:
            attrs = f'{attrs} fill="#C86D3B"'
        return f"<text{attrs}>[{slot}?]</text>"

    front_svg = tag_re.sub(_replace, svg)
    return front_svg, svg, hidden_labels


def parse_document_units(markdown: str) -> list[LocalStudyUnit]:
    """Parse Markdown + LaTeX + inline `<svg>` into atomic pedagogical units."""
    lines = markdown.replace("\r\n", "\n").split("\n")
    i = 0
    if lines and lines[0].strip() == "---":
        i = 1
        while i < len(lines) and lines[i].strip() != "---":
            i += 1
        if i < len(lines):
            i += 1

    units: list[LocalStudyUnit] = []
    current_section = ""
    last_context = ""

    def _is_boilerplate(txt: str) -> bool:
        low = _strip_accents(txt)
        return "se detectaron" in low and "trazos manuscritos" in low

    while i < len(lines):
        raw = lines[i]
        trimmed = raw.strip()
        if not trimmed or trimmed in ("---", "***") or trimmed.startswith("```"):
            i += 1
            continue

        hm = re.match(r"^#{1,3}\s+(.+)$", trimmed)
        if hm:
            heading = hm.group(1).strip()
            if not re.match(r"^(?:Página|Page)\s+\d+$", heading, flags=re.IGNORECASE):
                current_section = heading
            i += 1
            continue

        if trimmed.lower().startswith("<svg"):
            buf = [raw]
            while "</svg>" not in "\n".join(buf).lower() and i + 1 < len(lines):
                i += 1
                buf.append(lines[i])
            i += 1
            svg = "\n".join(buf).strip()
            units.append(
                LocalStudyUnit(
                    kind="svg_diagram",
                    section_title=current_section,
                    content=svg,
                    context_text=last_context,
                    labels=_extract_svg_labels(svg),
                )
            )
            continue

        if trimmed.startswith("$$"):
            eq_parts: list[str] = []
            if len(trimmed) > 4 and trimmed.endswith("$$"):
                eq_parts.append(trimmed[2:-2].strip())
                i += 1
            else:
                rest = trimmed[2:].strip()
                if rest:
                    eq_parts.append(rest)
                i += 1
                while i < len(lines) and not lines[i].strip().endswith("$$"):
                    eq_parts.append(lines[i].strip())
                    i += 1
                if i < len(lines):
                    before = lines[i].strip()[:-2].strip()
                    if before:
                        eq_parts.append(before)
                    i += 1
            eq = " ".join(p for p in eq_parts if p).strip()
            if eq:
                ctx = last_context
                if not ctx and i < len(lines):
                    nxt = lines[i].strip()
                    if nxt and not nxt.startswith(("#", "<svg", "$$")):
                        ctx = nxt
                units.append(
                    LocalStudyUnit(
                        kind="equation",
                        section_title=current_section,
                        content=eq,
                        context_text=ctx,
                    )
                )
            continue

        if trimmed.startswith(">"):
            q_parts: list[str] = []
            while i < len(lines) and lines[i].strip().startswith(">"):
                part = lines[i].strip()[1:].strip()
                if part:
                    q_parts.append(part)
                i += 1
            joined = " ".join(q_parts).strip()
            if joined and not _is_boilerplate(joined):
                lm = re.match(r"^\*\*([^*]+?)\*\*\s*(.*)$", joined)
                label = ""
                body = joined
                if lm:
                    label = re.sub(r":\s*$", "", lm.group(1)).strip()
                    body = re.sub(r"^:\s*", "", lm.group(2)).strip()
                units.append(
                    LocalStudyUnit(
                        kind="callout",
                        section_title=current_section,
                        content=body or joined,
                        label=label,
                    )
                )
                last_context = body or joined
            continue

        if re.match(r"^\s*(?:[-*]|\d+\.)\s+", raw):
            bullet_items: list[str] = []
            while i < len(lines) and re.match(r"^\s*(?:[-*]|\d+\.)\s+", lines[i]):
                item = re.sub(r"^(?:[-*]|\d+\.)\s+", "", lines[i].strip()).strip()
                if item:
                    bullet_items.append(item)
                i += 1
            if bullet_items:
                units.append(
                    LocalStudyUnit(
                        kind="bullet_group",
                        section_title=current_section,
                        content="\n".join(bullet_items),
                        items=bullet_items,
                    )
                )
                last_context = ". ".join(bullet_items)
            continue

        p_lines: list[str] = []
        while i < len(lines):
            cur = lines[i].strip()
            if (
                not cur
                or cur in ("---", "***")
                or cur.startswith(("#", ">", "<svg", "$$", "```"))
                or re.match(r"^(?:[-*]|\d+\.)\s+", cur)
            ):
                break
            p_lines.append(cur)
            i += 1
        para = " ".join(p_lines).strip()
        if not para or _is_boilerplate(para):
            continue
        last_context = para

        low = _strip_accents(para)
        is_cond = bool(
            re.search(
                r"\b(si y solo si|si\b.*\bentonces|sea\b.*\btal que|cuando\b|bajo la condicion|if\b.*\bthen|iff|provided that)\b",
                low,
            )
            or "⇒" in para
            or r"\Rightarrow" in para
        )
        is_def = bool(
            re.search(
                r"\b(se define como|es un|es una|consiste en|denominamos|llamamos|is defined as|refers to)\b",
                low,
            )
        )
        kind = "conditional" if is_cond else ("definition" if is_def else "paragraph")
        units.append(LocalStudyUnit(kind=kind, section_title=current_section, content=para))

    return units


def _split_hypothesis_conclusion(text: str) -> tuple[str, str]:
    m_es = re.search(
        r"\b(?:si|cuando|sea|dadas?|bajo)\b\s+([^,.;]+?)\s*(?:,|entonces|se cumple que|implica|⇒)\s*(.+)$",
        text,
        flags=re.IGNORECASE,
    )
    if m_es:
        return m_es.group(1).strip(), m_es.group(2).strip()
    m_en = re.search(
        r"\b(?:if|when|let|given|provided)\b\s+([^,.;]+?)\s*(?:,|then|implies|⇒)\s*(.+)$",
        text,
        flags=re.IGNORECASE,
    )
    if m_en:
        return m_en.group(1).strip(), m_en.group(2).strip()
    clauses = [c.strip() for c in re.split(r"[.;]\s+", text) if c.strip()]
    if len(clauses) >= 2:
        return clauses[0], ". ".join(clauses[1:])
    return text, text


def _build_text_rubric(text: str, glossary: list[str], *, is_en: bool) -> dict[str, Any]:
    clauses = [c.strip() for c in re.split(r"(?<=[.;])\s+", text) if len(c.strip()) >= 12]
    if len(clauses) >= 2:
        p3 = (
            clauses[2]
            if len(clauses) >= 3
            else (
                f"Uses exact domain terminology: {', '.join(glossary[:3])}."
                if is_en
                else f"Utiliza la terminología exacta: {', '.join(glossary[:3])}."
            )
        )
        return {
            "propositions": [
                {"id": "p1", "statement": clauses[0], "required": True, "weight": 0.45},
                {"id": "p2", "statement": clauses[1], "required": True, "weight": 0.35},
                {"id": "p3", "statement": p3, "required": False, "weight": 0.20},
            ],
            "common_misconception": (
                "Giving an informal intuition without stating the formal condition."
                if is_en
                else "Dar una intuición vaga sin precisar las condiciones formales."
            ),
        }
    return {
        "propositions": [
            {"id": "p1", "statement": text, "required": True, "weight": 0.65},
            {
                "id": "p2",
                "statement": (
                    f"Integrates key terms ({', '.join(glossary[:3])}) accurately."
                    if is_en
                    else f"Integra con precisión los términos clave ({', '.join(glossary[:3])})."
                ),
                "required": False,
                "weight": 0.35,
            },
        ],
        "common_misconception": (
            "Omitting necessary scope or boundary constraints."
            if is_en
            else "Omitir el alcance o las restricciones de validez."
        ),
    }


def _synthesize_card_dict(
    unit: LocalStudyUnit,
    *,
    title: str,
    doc_glossary: list[str],
    language: str,
    output_graphics_dir: Path | None,
) -> dict[str, Any] | None:
    is_en = language == "en"
    topic = unit.section_title or title
    unit_terms = extract_glossary_terms(
        f"{unit.section_title} {unit.label} {unit.content} {unit.context_text}"
    )
    glossary = unit_terms or doc_glossary

    if unit.kind == "svg_diagram":
        if not unit.labels:
            return None
        front_svg, back_svg, hidden = occlude_svg_labels(unit.content, max_hidden=2)
        if not hidden:
            return None
        slots = ", ".join(f"[{idx + 1}?]" for idx in range(len(hidden)))
        props = [
            {
                "id": f"p{idx + 1}",
                "statement": (
                    f'Identifies hidden label [{idx + 1}?] as "{lbl}".'
                    if is_en
                    else f'Identifica la etiqueta oculta [{idx + 1}?] como "{lbl}".'
                ),
                "required": True,
                "weight": 0.65 if len(hidden) == 1 else 0.35,
            }
            for idx, lbl in enumerate(hidden)
        ]
        props.append(
            {
                "id": f"p{len(hidden) + 1}",
                "statement": (
                    "Explains the geometric/physical relationship depicted in the diagram."
                    if is_en
                    else "Explica la relación geométrica o física representada en el diagrama."
                ),
                "required": False,
                "weight": 0.35 if len(hidden) == 1 else 0.30,
            }
        )
        front_path: str | None = None
        back_path: str | None = None
        if output_graphics_dir is not None:
            output_graphics_dir.mkdir(parents=True, exist_ok=True)
            fp = output_graphics_dir / "front.svg"
            bp = output_graphics_dir / "back.svg"
            fp.write_text(front_svg, encoding="utf-8")
            bp.write_text(back_svg, encoding="utf-8")
            front_path = str(fp)
            back_path = str(bp)

        ctx_line = f"{unit.context_text}\n\n" if unit.context_text else ""
        return {
            "title": f"Diagram analysis: {topic}" if is_en else f"Predicción visual: {topic}",
            "archetype": "visual_prediction",
            "prompt_latex": (
                f'Inspect the diagram for "{topic}" and determine the occluded label(s) {slots}.'
                if is_en
                else f'Observa el diagrama de "{topic}" e identifica las etiquetas ocultas {slots}.'
            ),
            "formal_synthesis_latex": (
                f"{ctx_line}Complete diagram labels: {' · '.join(hidden)}"
                if is_en
                else f"{ctx_line}Etiquetas completas del diagrama: {' · '.join(hidden)}"
            ),
            "glossary_terms": list(dict.fromkeys([*glossary, *hidden]))[:6],
            "atomic_rubric": {
                "propositions": props,
                "common_misconception": (
                    "Swapping axes, signs, or direction of arrows."
                    if is_en
                    else "Intercambiar ejes, signos o el sentido de las flechas."
                ),
            },
            "front_svg_content": front_svg,
            "back_svg_content": back_svg,
            "front_svg_path": front_path,
            "back_svg_path": back_path,
            "graphic_engine": "local_svg",
        }

    if unit.kind == "callout":
        low_label = _strip_accents(unit.label)
        is_hyp = any(
            k in low_label
            for k in (
                "teorema", "theorem", "lema", "lemma", "proposicion",
                "proposition", "corolario", "corollary", "propiedad", "property",
            )
        )
        card_title = f"{unit.label} · {topic}" if unit.label else topic
        if is_hyp:
            hyp, conc = _split_hypothesis_conclusion(unit.content)
            return {
                "title": card_title,
                "archetype": "hypothesis_breaker",
                "prompt_latex": (
                    f"For {card_title}: state the exact hypotheses required and explain what conclusion fails if a boundary condition is relaxed."
                    if is_en
                    else f"Para {card_title}: enuncia las hipótesis exactas requeridas y explica qué parte de la conclusión falla si se relaja una condición."
                ),
                "formal_synthesis_latex": unit.content,
                "glossary_terms": glossary,
                "atomic_rubric": {
                    "propositions": [
                        {
                            "id": "p1",
                            "statement": (
                                f"States the necessary hypotheses: {hyp}"
                                if is_en
                                else f"Enuncia las hipótesis necesarias: {hyp}"
                            ),
                            "required": True,
                            "weight": 0.4,
                        },
                        {
                            "id": "p2",
                            "statement": (
                                f"States the conclusion accurately: {conc}"
                                if is_en
                                else f"Formula la conclusión con precisión: {conc}"
                            ),
                            "required": True,
                            "weight": 0.35,
                        },
                        {
                            "id": "p3",
                            "statement": (
                                "Identifies how violating a hypothesis breaks the result."
                                if is_en
                                else "Identifica cómo la violación de una hipótesis invalida el resultado."
                            ),
                            "required": False,
                            "weight": 0.25,
                        },
                    ],
                    "common_misconception": (
                        "Applying the theorem without verifying domain/regularity hypotheses."
                        if is_en
                        else "Aplicar el resultado sin comprobar las hipótesis de dominio o regularidad."
                    ),
                },
            }
        return {
            "title": card_title,
            "archetype": "oral_synthesis",
            "prompt_latex": (
                f'Formulate "{card_title}" formally and explain the role of its key terms ({", ".join(glossary[:3])}).'
                if is_en
                else f'Formula con rigor "{card_title}" y explica el papel de sus términos clave ({", ".join(glossary[:3])}).'
            ),
            "formal_synthesis_latex": unit.content,
            "glossary_terms": glossary,
            "atomic_rubric": _build_text_rubric(unit.content, glossary, is_en=is_en),
        }

    if unit.kind == "equation":
        eq = unit.content
        lhs = eq.split("=")[0].strip() if "=" in eq else ""
        ctx_note = f"{unit.context_text}\n\n" if unit.context_text else ""
        card_title = (
            (f"Equation for {lhs} ({topic})" if is_en else f"Ecuación de {lhs} · {topic}")
            if lhs
            else (f"Governing relation · {topic}" if is_en else f"Relación formal · {topic}")
        )
        prompt = (
            (
                f'In "{topic}", express {lhs} = [?] and interpret each symbol and its regime of validity.'
                if is_en
                else f'En "{topic}", deduce y expresa {lhs} = [?] e interpreta el significado de cada símbolo y su dominio de validez.'
            )
            if lhs
            else (
                f'State the governing equation in "{topic}" ({", ".join(glossary[:2])}) and explain its meaning.'
                if is_en
                else f'Enuncia la ecuación fundamental de "{topic}" ({", ".join(glossary[:2])}) y explica su significado formal.'
            )
        )
        return {
            "title": card_title,
            "archetype": "oral_synthesis",
            "prompt_latex": prompt,
            "formal_synthesis_latex": f"{ctx_note}$$\n{eq}\n$$",
            "glossary_terms": glossary,
            "atomic_rubric": {
                "propositions": [
                    {
                        "id": "p1",
                        "statement": (
                            f"Writes the exact relation: ${eq}$"
                            if is_en
                            else f"Escribe o enuncia la relación exacta: ${eq}$"
                        ),
                        "required": True,
                        "weight": 0.5,
                    },
                    {
                        "id": "p2",
                        "statement": (
                            "Defines the variables and operators appearing in the expression."
                            if is_en
                            else "Define las variables y operadores que intervienen en la expresión."
                        ),
                        "required": True,
                        "weight": 0.3,
                    },
                    {
                        "id": "p3",
                        "statement": (
                            "Explains the conditions or hypotheses under which the equation holds."
                            if is_en
                            else "Explica las condiciones o hipótesis bajo las cuales se cumple."
                        ),
                        "required": False,
                        "weight": 0.2,
                    },
                ],
                "common_misconception": (
                    "Omitting signs, normalization constants, or domain constraints."
                    if is_en
                    else "Omitir signos, constantes de normalización o restricciones del dominio."
                ),
            },
        }

    if unit.kind == "conditional":
        hyp, conc = _split_hypothesis_conclusion(unit.content)
        key_hint = glossary[0] if glossary else topic
        return {
            "title": f"Conditions for {key_hint}" if is_en else f"Condiciones de {key_hint}",
            "archetype": "hypothesis_breaker",
            "prompt_latex": (
                f'What condition guarantees "{conc}" in {topic}, and what happens when "{hyp}" fails?'
                if is_en
                else f'¿Qué condición garantiza "{conc}" en {topic}, y qué ocurre si falla "{hyp}"?'
            ),
            "formal_synthesis_latex": unit.content,
            "glossary_terms": glossary,
            "atomic_rubric": {
                "propositions": [
                    {"id": "p1", "statement": hyp, "required": True, "weight": 0.45},
                    {"id": "p2", "statement": conc, "required": True, "weight": 0.35},
                    {
                        "id": "p3",
                        "statement": (
                            "Describes the consequence of violating the condition."
                            if is_en
                            else "Describe la consecuencia de incumplir la condición."
                        ),
                        "required": False,
                        "weight": 0.2,
                    },
                ],
                "common_misconception": (
                    "Confusing necessary with sufficient conditions."
                    if is_en
                    else "Confundir condición necesaria con condición suficiente."
                ),
            },
        }

    if unit.kind == "bullet_group":
        preview = unit.items[:4]
        if not preview:
            return None
        n = len(preview)
        w = round(1.0 / n, 2)
        props = []
        for idx, item in enumerate(preview):
            adj_w = round(1.0 - w * (n - 1), 2) if idx == n - 1 else w
            props.append(
                {
                    "id": f"p{idx + 1}",
                    "statement": item,
                    "required": idx < 2,
                    "weight": adj_w,
                }
            )
        return {
            "title": (
                f"Properties & structure: {topic}"
                if is_en
                else f"Propiedades y estructura: {topic}"
            ),
            "archetype": "oral_synthesis",
            "prompt_latex": (
                f'Reconstruct the {n} key components/properties of "{topic}" without omitting their dependencies.'
                if is_en
                else f'Reconstruye los {n} componentes o propiedades clave de "{topic}" sin omitir sus dependencias.'
            ),
            "formal_synthesis_latex": "\n".join(f"- {it}" for it in preview),
            "glossary_terms": glossary,
            "atomic_rubric": {
                "propositions": props,
                "common_misconception": (
                    "Missing one of the structural branches or criteria."
                    if is_en
                    else "Omitir alguna de las ramas o criterios estructurales."
                ),
            },
        }

    if len(unit.content) < 30:
        return None
    head_term = glossary[0] if glossary else topic
    return {
        "title": f"{head_term} · {topic}" if is_en else f"{head_term} en {topic}",
        "archetype": "oral_synthesis",
        "prompt_latex": (
            f'Explain "{head_term}" in the context of {topic} and summarize its formal role.'
            if is_en
            else f'Explica "{head_term}" en el contexto de {topic} y sintetiza su papel formal.'
        ),
        "formal_synthesis_latex": unit.content,
        "glossary_terms": glossary,
        "atomic_rubric": _build_text_rubric(unit.content, glossary, is_en=is_en),
    }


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


def distill_flashcards_locally(
    *,
    title: str,
    subject_area: str,
    corpus: str,
    language: str = "es",
    max_cards: int = 4,
    notebook_id: str | None = None,
    existing_concepts: list[dict[str, Any]] | None = None,
    output_graphics_dir: Path | None = None,
    embed_fn: Callable[[list[str]], list[list[float]]] | None = None,
) -> dict[str, Any]:
    """Distill multi-archetype flashcards and atomic rubrics purely algorithmically.

    When `embed_fn` is provided, uses dense embeddings for semantic deduplication and
    cross-notebook `semantic_bridge` candidate selection (falling back gracefully to
    lexical similarity if embedding fails or returns empty vectors).
    """
    units = parse_document_units(corpus)
    doc_glossary = extract_glossary_terms(corpus, max_terms=12)
    is_en = language == "en"

    tf: dict[str, int] = {}
    for tok in _tokenize(corpus):
        tf[tok] = tf.get(tok, 0) + 1

    def _score(u: LocalStudyUnit) -> float:
        base_map = {
            "callout": 10.0,
            "svg_diagram": 9.5 if u.labels else 3.0,
            "equation": 9.0 if u.context_text else 7.0,
            "conditional": 8.5,
            "definition": 8.0,
            "bullet_group": 7.2 if len(u.items) >= 2 else 4.0,
            "paragraph": 5.5 if len(u.content) >= 45 else 2.0,
        }
        base = base_map.get(u.kind, 4.0)
        toks = set(_tokenize(f"{u.section_title} {u.content} {u.context_text}"))
        salience = sum(min(3, tf.get(t, 1)) * 0.25 for t in toks)
        return base + min(salience, 4.0)

    ranked = sorted(units, key=_score, reverse=True)
    cards: list[dict[str, Any]] = []
    card_embeddings: list[list[float]] = []

    def _is_dup(cand: dict[str, Any]) -> tuple[bool, list[float]]:
        c_title = str(cand["title"]).strip().lower()
        c_blob = f"{cand['title']} {cand['prompt_latex']}"
        c_vec_list = _safe_embed(embed_fn, [c_blob])
        c_vec = c_vec_list[0] if c_vec_list else []
        for idx, ex in enumerate(cards):
            if str(ex["title"]).strip().lower() == c_title:
                return True, c_vec
            if hybrid_semantic_similarity(c_blob, f"{ex['title']} {ex['prompt_latex']}") >= 0.72:
                return True, c_vec
            # E5-style dense embeddings cluster higher than Gemini, so use >= 0.92.
            if (
                c_vec
                and idx < len(card_embeddings)
                and card_embeddings[idx]
                and _vec_cosine(c_vec, card_embeddings[idx]) >= 0.92
            ):
                return True, c_vec
        return False, c_vec

    for unit in ranked:
        if len(cards) >= max_cards:
            break
        card = _synthesize_card_dict(
            unit,
            title=title,
            doc_glossary=doc_glossary,
            language=language,
            output_graphics_dir=output_graphics_dir,
        )
        if card is not None:
            is_duplicate, c_vec = _is_dup(card)
            if not is_duplicate:
                cards.append(card)
                card_embeddings.append(c_vec)

    # Cross-notebook semantic_bridge when related prior concepts exist
    other_concepts = [
        c
        for c in (existing_concepts or [])
        if str(c.get("notebook_id") or "") and str(c.get("notebook_id")) != str(notebook_id or "")
    ]
    if max_cards >= 3 and len(cards) < max_cards and other_concepts and ranked:
        anchor = ranked[0]
        anchor_blob = f"{anchor.section_title} {anchor.content} {anchor.context_text}"
        best_other: dict[str, Any] | None = None
        best_sim = 0.0

        anchor_vecs = _safe_embed(embed_fn, [anchor_blob])
        anchor_vec = anchor_vecs[0] if anchor_vecs else []
        if anchor_vec:
            cand_vecs: list[list[float]] = [[] for _ in other_concepts]
            missing_indices: list[int] = []
            missing_texts: list[str] = []
            for idx, oc in enumerate(other_concepts):
                raw_emb = oc.get("embedding_json")
                parsed_vec: list[float] = []
                if isinstance(raw_emb, list) and len(raw_emb) == len(anchor_vec):
                    parsed_vec = [float(x) for x in raw_emb]
                elif isinstance(raw_emb, str) and raw_emb.strip():
                    try:
                        loaded = json.loads(raw_emb)
                        if isinstance(loaded, list) and len(loaded) == len(anchor_vec):
                            parsed_vec = [float(x) for x in loaded]
                    except Exception:
                        parsed_vec = []
                if parsed_vec:
                    cand_vecs[idx] = parsed_vec
                else:
                    missing_indices.append(idx)
                    missing_texts.append(f"{oc.get('title', '')} {oc.get('summary_latex', '')}".strip())
            if missing_texts:
                computed = _safe_embed(embed_fn, missing_texts)
                for idx, vec in zip(missing_indices, computed, strict=False):
                    cand_vecs[idx] = vec

            # Calibrated on live multilingual-e5-small (384d): unrelated ~0.85, related bridge ~0.88, paraphrase ~0.95.
            min_emb_sim = 0.86 if len(anchor_vec) >= 128 else 0.55
            max_emb_sim = 0.915 if len(anchor_vec) >= 128 else 0.90
            for idx, oc in enumerate(other_concepts):
                c_vec = cand_vecs[idx]
                if not c_vec or len(c_vec) != len(anchor_vec):
                    continue
                sim = _vec_cosine(anchor_vec, c_vec)
                if min_emb_sim <= sim <= max_emb_sim and sim > best_sim:
                    best_sim = sim
                    best_other = oc

        if best_other is None:
            for oc in other_concepts:
                sim = hybrid_semantic_similarity(
                    anchor_blob,
                    f"{oc.get('title', '')} {oc.get('summary_latex', '')}",
                )
                if 0.20 <= sim <= 0.72 and sim > best_sim:
                    best_sim = sim
                    best_other = oc
        if best_other is not None:
            local_topic = anchor.section_title or title
            other_title = str(best_other.get("title") or "Concepto previo")
            other_nb = str(best_other.get("notebook_title") or "")
            bridge_card = {
                "title": (
                    f"Structural link: {local_topic} & {other_title}"
                    if is_en
                    else f"Vínculo estructural: {local_topic} y {other_title}"
                ),
                "archetype": "semantic_bridge",
                "prompt_latex": (
                    f'Contrast the structural invariants of "{local_topic}" ({title}) with "{other_title}" ({other_nb}). Which conditions carry over and where do they diverge?'
                    if is_en
                    else f'Contrasta las invariantes estructurales de "{local_topic}" ({title}) con "{other_title}" ({other_nb}). ¿Qué condiciones se conservan y en qué punto divergen?'
                ),
                "formal_synthesis_latex": (
                    f"{anchor.content}\n\nConnection with {other_title}: {best_other.get('summary_latex', '')}"
                    if is_en
                    else f"{anchor.content}\n\nConexión con {other_title}: {best_other.get('summary_latex', '')}"
                ),
                "glossary_terms": extract_glossary_terms(
                    f"{local_topic} {other_title} {anchor.content}"
                ),
                "atomic_rubric": {
                    "propositions": [
                        {
                            "id": "p1",
                            "statement": (
                                f"States the core property of {local_topic} accurately."
                                if is_en
                                else f"Enuncia con precisión la propiedad central de {local_topic}."
                            ),
                            "required": True,
                            "weight": 0.4,
                        },
                        {
                            "id": "p2",
                            "statement": (
                                f"Identifies the shared structural principle with {other_title}."
                                if is_en
                                else f"Identifica el principio estructural compartido con {other_title}."
                            ),
                            "required": True,
                            "weight": 0.35,
                        },
                        {
                            "id": "p3",
                            "statement": (
                                "Specifies the boundary condition or difference between both domains."
                                if is_en
                                else "Especifica la condición de frontera o diferencia entre ambos dominios."
                            ),
                            "required": False,
                            "weight": 0.25,
                        },
                    ],
                    "common_misconception": (
                        "Treating both concepts as identical without checking domain hypotheses."
                        if is_en
                        else "Equiparar ambos conceptos sin verificar sus hipótesis de validez."
                    ),
                },
            }
            is_bridge_dup, _ = _is_dup(bridge_card)
            if not is_bridge_dup:
                cards.append(bridge_card)

    if not cards:
        summary_text = corpus.strip()[:500] if corpus.strip() else f"{title} ({subject_area})"
        terms = doc_glossary or [title]
        cards.append(
            {
                "title": f"Core structure · {title}" if is_en else f"Estructura central · {title}",
                "archetype": "oral_synthesis",
                "prompt_latex": (
                    f"Explain the core definitions, governing equations, and relationships in {title}."
                    if is_en
                    else f"Explica las definiciones, ecuaciones y relaciones principales desarrolladas en {title}."
                ),
                "formal_synthesis_latex": summary_text,
                "glossary_terms": terms,
                "atomic_rubric": {
                    "propositions": [
                        {
                            "id": "p1",
                            "statement": (
                                f"Defines the primary concepts of {title} accurately."
                                if is_en
                                else f"Articula con precisión los conceptos centrales de {title}."
                            ),
                            "required": True,
                            "weight": 0.6,
                        },
                        {
                            "id": "p2",
                            "statement": (
                                f"Connects key terms ({', '.join(terms[:3])}) coherently."
                                if is_en
                                else f"Relaciona coherentemente los términos clave ({', '.join(terms[:3])})."
                            ),
                            "required": False,
                            "weight": 0.4,
                        },
                    ],
                    "common_misconception": "",
                },
            }
        )

    concept_title = str(cards[0]["title"]) if len(cards) == 1 else title
    summary_latex = (
        ranked[0].content[:400]
        if ranked
        else (corpus.strip()[:400] if corpus.strip() else title)
    )
    for card in cards:
        props = (card.get("atomic_rubric") or {}).get("propositions") or []
        if props:
            total_w = sum(float(p.get("weight", 0.0)) for p in props)
            if total_w > 0 and not math.isclose(total_w, 1.0, abs_tol=1e-2):
                for p in props:
                    p["weight"] = round(float(p["weight"]) / total_w, 2)

    return {
        "concept_title": concept_title,
        "summary_latex": summary_latex,
        "cards": cards[:max_cards],
    }
