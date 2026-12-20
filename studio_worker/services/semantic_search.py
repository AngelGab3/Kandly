"""Semantic + mathematical lexical search across handwritten notebook pages and distilled concepts."""

from __future__ import annotations

import json
import math
import re
from typing import Any

from studio_worker.adapters.llm_router import LlmPort
from studio_worker.adapters.vault_sqlite import VaultRepository
from studio_worker.domain.notebook_models import AnchorBBox, NotebookSearchHitDto


def _cosine_sim(a: list[float], b: list[float]) -> float:
    if not a or not b or len(a) != len(b):
        return 0.0
    dot = sum(x * y for x, y in zip(a, b, strict=False))
    na = math.sqrt(sum(x * x for x in a))
    nb = math.sqrt(sum(y * y for y in b))
    if na <= 1e-12 or nb <= 1e-12:
        return 0.0
    return dot / (na * nb)


def _tokenize(text: str) -> set[str]:
    clean = text.lower()
    tokens = set(re.findall(r"[a-zA-Záéíóúñü0-9_\\]+", clean))
    # Add character 3-grams for partial Spanish/English/LaTeX fuzzy matching
    compact = re.sub(r"\s+", " ", clean).strip()
    if len(compact) >= 3:
        for i in range(len(compact) - 2):
            tokens.add(compact[i : i + 3])
    return tokens


def _lexical_score(query: str, text: str) -> float:
    if not query.strip() or not text.strip():
        return 0.0
    q_low = query.strip().lower()
    t_low = text.lower()
    exact_boost = 0.45 if q_low in t_low else 0.0
    q_toks = _tokenize(q_low)
    t_toks = _tokenize(t_low)
    if not q_toks or not t_toks:
        return exact_boost
    overlap = len(q_toks & t_toks) / max(1, len(q_toks))
    return min(1.0, exact_boost + 0.55 * overlap)


def _extract_snippet(query: str, text: str, max_len: int = 180) -> str:
    clean = " ".join(text.split())
    if not clean:
        return ""
    idx = clean.lower().find(query.strip().lower())
    if idx < 0:
        return clean[:max_len] + ("…" if len(clean) > max_len else "")
    start = max(0, idx - 45)
    end = min(len(clean), idx + max_len - 45)
    prefix = "…" if start > 0 else ""
    suffix = "…" if end < len(clean) else ""
    return f"{prefix}{clean[start:end]}{suffix}"


def index_page_for_search(
    vault: VaultRepository,
    page_id: str,
    ocr_markdown: str,
    router: LlmPort | None = None,
    extra_text: str = "",
) -> list[float] | None:
    """Persist OCR markdown and compute embedding when router has an embedding model ready."""
    emb: list[float] | None = None
    embed_source = "\n".join(t for t in (ocr_markdown, extra_text) if t.strip()).strip()
    if router is not None and embed_source:
        try:
            vecs = router.embed_texts([embed_source[:4000]])
            if vecs and vecs[0]:
                emb = [float(x) for x in vecs[0]]
        except Exception:
            emb = None
    vault.update_page_ocr_and_embedding(page_id, ocr_markdown, embedding=emb)
    return emb


def index_notebook_page_from_vault(
    vault: VaultRepository,
    page_id: str,
    router: LlmPort | None = None,
) -> list[float] | None:
    """Recompute and store page embedding from a page's OCR markdown + text/LaTeX canvas objects."""
    rows = vault.list_searchable_pages()
    match = next((r for r in rows if str(r["page_id"]) == page_id), None)
    if match is None:
        return None
    ocr = str(match.get("ocr_markdown") or "")
    combined = str(match.get("combined_text") or "")
    extra = combined[len(ocr) :].strip() if combined.startswith(ocr) else combined
    if not ocr.strip() and not extra.strip():
        vault.update_page_ocr_and_embedding(
            page_id,
            ocr,
            embedding=None,
            clear_embedding=True,
        )
        return None
    return index_page_for_search(
        vault=vault,
        page_id=page_id,
        ocr_markdown=ocr,
        router=router,
        extra_text=extra,
    )


def reindex_all_notebooks(
    vault: VaultRepository,
    router: LlmPort | None = None,
    notebook_id: str | None = None,
) -> dict[str, Any]:
    """Backfill or refresh embeddings across all notebook pages and concepts in the vault."""
    pages = vault.list_searchable_pages()
    if notebook_id:
        pages = [p for p in pages if str(p["notebook_id"]) == notebook_id]

    pages_scanned = len(pages)
    pages_indexed = 0
    embeddings_computed = 0

    for row in pages:
        pid = str(row["page_id"])
        ocr = str(row.get("ocr_markdown") or "")
        combined = str(row.get("combined_text") or "")
        extra = combined[len(ocr) :].strip() if combined.startswith(ocr) else combined
        if not ocr.strip() and not extra.strip():
            continue
        emb = index_page_for_search(
            vault=vault,
            page_id=pid,
            ocr_markdown=ocr,
            router=router,
            extra_text=extra,
        )
        pages_indexed += 1
        if emb is not None:
            embeddings_computed += 1

    concepts = vault.list_concepts_for_notebook(notebook_id)
    concepts_scanned = len(concepts)
    concept_embeddings_computed = 0
    if router is not None and concepts:
        for concept in concepts:
            cid = str(concept.get("id") or "")
            if not cid:
                continue
            text = f"{concept.get('title') or ''}\n{concept.get('summary_latex') or ''}".strip()
            if not text:
                continue
            try:
                vecs = router.embed_texts([text[:4000]])
                if vecs and vecs[0]:
                    vault.update_concept_embedding(cid, [float(x) for x in vecs[0]])
                    concept_embeddings_computed += 1
            except Exception:
                continue

    return {
        "pages_scanned": pages_scanned,
        "pages_indexed": pages_indexed,
        "embeddings_computed": embeddings_computed,
        "concepts_scanned": concepts_scanned,
        "concept_embeddings_computed": concept_embeddings_computed,
    }


def search_notebooks_semantic(
    query: str,
    vault: VaultRepository,
    router: LlmPort | None = None,
    limit: int = 15,
) -> list[NotebookSearchHitDto]:
    """Rank handwritten pages & anchored concepts using embeddings + lexical fallback."""
    q = query.strip()
    if not q:
        return []

    query_vec: list[float] | None = None
    if router is not None:
        try:
            embed_query_fn = getattr(router, "embed_query", None)
            if callable(embed_query_fn):
                raw_q_vec = embed_query_fn(q)
                if raw_q_vec:
                    query_vec = [float(x) for x in raw_q_vec]
            else:
                vecs = router.embed_texts([q])
                if vecs and vecs[0]:
                    query_vec = [float(x) for x in vecs[0]]
        except Exception:
            query_vec = None

    best_by_page: dict[str, NotebookSearchHitDto] = {}

    # 1. Search handwritten note_pages (OCR + LaTeX + text boxes)
    for row in vault.list_searchable_pages():
        combined = f"{row['notebook_title']}\n{row.get('combined_text') or ''}"
        lex = _lexical_score(q, combined)
        sem = 0.0
        raw_emb = row.get("embedding_json")
        if query_vec and raw_emb:
            try:
                page_vec = [float(x) for x in json.loads(str(raw_emb))]
                sem = max(0.0, _cosine_sim(query_vec, page_vec))
            except Exception:
                sem = 0.0
        score = max(lex, 0.65 * sem + 0.35 * lex) if sem > 0 else lex
        if score < 0.14:
            continue

        pid = str(row["page_id"])
        best_by_page[pid] = NotebookSearchHitDto(
            notebook_id=str(row["notebook_id"]),
            notebook_title=str(row["notebook_title"]),
            subject_area=str(row["subject_area"]),
            page_id=pid,
            page_index=int(row["page_index"]),
            snippet=_extract_snippet(q, str(row.get("combined_text") or row["notebook_title"])),
            anchor_bbox=None,
            score=round(score, 4),
        )

    # 2. Search distilled anchored concepts (often carry exact anchor_bbox!)
    for co in vault.list_concepts_for_notebook(None):
        text = f"{co['title']}\n{co.get('summary_latex') or ''}\n{co.get('notebook_title') or ''}"
        lex = _lexical_score(q, text)
        sem = 0.0
        raw_emb = co.get("embedding_json")
        if query_vec and raw_emb:
            try:
                c_vec = [float(x) for x in json.loads(str(raw_emb))]
                sem = max(0.0, _cosine_sim(query_vec, c_vec))
            except Exception:
                sem = 0.0
        score = max(lex, 0.70 * sem + 0.30 * lex) if sem > 0 else lex
        if score < 0.16:
            continue

        pid = str(co.get("page_id") or "")
        bbox_obj: AnchorBBox | None = None
        raw_bbox = co.get("anchor_bbox_json")
        if isinstance(raw_bbox, str) and raw_bbox.strip():
            try:
                parsed: dict[str, Any] = json.loads(raw_bbox)
                bbox_obj = AnchorBBox(**parsed)
            except Exception:
                bbox_obj = None

        hit = NotebookSearchHitDto(
            notebook_id=str(co["notebook_id"]),
            notebook_title=str(co.get("notebook_title") or ""),
            subject_area=str(co["subject_area"]),
            page_id=pid,
            page_index=int(co.get("page_index") or 0),
            snippet=f"{co['title']} — {_extract_snippet(q, str(co.get('summary_latex') or ''))}",
            anchor_bbox=bbox_obj,
            score=round(score, 4),
        )
        key = pid or f"concept_{co['id']}"
        prev = best_by_page.get(key)
        if prev is None or hit.score > prev.score or (hit.anchor_bbox is not None and prev.anchor_bbox is None):
            best_by_page[key] = hit

    ranked = sorted(best_by_page.values(), key=lambda h: h.score, reverse=True)
    return ranked[: max(1, limit)]
