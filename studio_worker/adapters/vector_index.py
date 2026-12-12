"""Pure NumPy cosine similarity search for concept deduplication & interleaving."""

from __future__ import annotations

import json
from collections.abc import Iterable
from typing import Any

import numpy as np


def cosine_similarity(a: np.ndarray, b: np.ndarray) -> float:
    na = float(np.linalg.norm(a))
    nb = float(np.linalg.norm(b))
    if na == 0.0 or nb == 0.0:
        return 0.0
    return float(np.dot(a, b) / (na * nb))


def find_best_duplicate(
    embedding: list[float],
    candidates: Iterable[dict[str, Any]],
    threshold: float = 0.90,
) -> dict[str, Any] | None:
    if not embedding:
        return None
    query = np.asarray(embedding, dtype=np.float32)
    best: tuple[float, dict[str, Any]] | None = None
    for row in candidates:
        emb_raw = row.get("embedding_json")
        if not emb_raw:
            continue
        vec = np.asarray(json.loads(str(emb_raw)), dtype=np.float32)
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
    cross_nb: list[tuple[float, dict[str, Any]]] = []
    same_nb: list[tuple[float, dict[str, Any]]] = []

    for row in candidates:
        if exclude_page_id and row.get("page_id") == exclude_page_id:
            continue
        emb_raw = row.get("embedding_json")
        if not emb_raw:
            continue
        vec = np.asarray(json.loads(str(emb_raw)), dtype=np.float32)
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
