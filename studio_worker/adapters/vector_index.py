"""Pure NumPy cosine similarity search for concept deduplication & interleaving."""

from __future__ import annotations

import json
from collections.abc import Iterable
from typing import Any

import numpy as np


def cosine_similarity(a: np.ndarray, b: np.ndarray) -> float:
    if a.ndim != 1 or b.ndim != 1 or a.shape != b.shape or a.size == 0:
        return 0.0
    na = float(np.linalg.norm(a))
    nb = float(np.linalg.norm(b))
    if na == 0.0 or nb == 0.0:
        return 0.0
    return float(np.dot(a, b) / (na * nb))


def _parse_vector(raw: Any) -> np.ndarray | None:
    if not raw:
        return None
    try:
        arr = np.asarray(json.loads(str(raw)), dtype=np.float32)
    except Exception:
        return None
    if arr.ndim != 1 or arr.size == 0:
        return None
    return arr


def find_best_duplicate(
    embedding: list[float],
    candidates: Iterable[dict[str, Any]],
    threshold: float = 0.90,
) -> dict[str, Any] | None:
    if not embedding:
        return None
    query = np.asarray(embedding, dtype=np.float32)
    if query.ndim != 1 or query.size == 0:
        return None
    best: tuple[float, dict[str, Any]] | None = None
    for row in candidates:
        vec = _parse_vector(row.get("embedding_json"))
        if vec is None or vec.shape != query.shape:
            continue
        sim = cosine_similarity(query, vec)
        if sim >= threshold and (best is None or sim > best[0]):
            item = dict(row)
            item["similarity"] = sim
            best = (sim, item)
    return best[1] if best else None


def find_best_interleaving_bridge(
    embedding: list[float],
    candidates: Iterable[dict[str, Any]],
    exclude_notebook_id: str | None,
    exclude_page_id: str | None = None,
    min_sim: float = 0.62,
    max_sim: float = 0.89,
) -> dict[str, Any] | None:
    if not embedding:
        return None
    query = np.asarray(embedding, dtype=np.float32)
    if query.ndim != 1 or query.size == 0:
        return None
    cross_nb: list[tuple[float, dict[str, Any]]] = []
    same_nb: list[tuple[float, dict[str, Any]]] = []

    for row in candidates:
        if exclude_page_id and row.get("page_id") == exclude_page_id:
            continue
        vec = _parse_vector(row.get("embedding_json"))
        if vec is None or vec.shape != query.shape:
            continue
        sim = cosine_similarity(query, vec)
        if min_sim <= sim <= max_sim:
            item = dict(row)
            item["similarity"] = sim
            if exclude_notebook_id and row.get("notebook_id") != exclude_notebook_id:
                cross_nb.append((sim, item))
            else:
                same_nb.append((sim, item))

    pool = cross_nb if cross_nb else same_nb
    if not pool:
        return None
    pool.sort(key=lambda x: x[0], reverse=True)
    return pool[0][1]
