"""Local SQLite knowledge vault with NumPy cosine search and human-readable Markdown mirrors."""

from __future__ import annotations

import json
import re
import sqlite3
import uuid
from datetime import date, datetime, timezone
from pathlib import Path
from typing import Any

import numpy as np


def _utc_now() -> str:
    return datetime.now(timezone.utc).isoformat()


def _slugify(text: str) -> str:
    cleaned = re.sub(r"[^a-zA-Z0-9_-]+", "_", text.strip())
    return cleaned.strip("_") or "notebook"


def _cosine_similarity(a: np.ndarray, b: np.ndarray) -> float:
    na = float(np.linalg.norm(a))
    nb = float(np.linalg.norm(b))
    if na == 0.0 or nb == 0.0:
        return 0.0
    return float(np.dot(a, b) / (na * nb))


class LocalVault:
    """Stores notebooks, pages, concepts (with embeddings), cards, FSRS states, and review logs."""

    def __init__(self, vault_dir: Path) -> None:
        self.vault_dir = Path(vault_dir)
        self.vault_dir.mkdir(parents=True, exist_ok=True)
        self.db_path = self.vault_dir / "knowledge.sqlite"
        self._conn = sqlite3.connect(str(self.db_path))
        self._conn.row_factory = sqlite3.Row
        self._conn.execute("PRAGMA foreign_keys = ON;")
        self._init_schema()

    def _init_schema(self) -> None:
        self._conn.executescript(
            """
            CREATE TABLE IF NOT EXISTS notebooks (
                id TEXT PRIMARY KEY,
                source_type TEXT NOT NULL,
                source_path TEXT NOT NULL UNIQUE,
                title TEXT NOT NULL,
                subject_area TEXT NOT NULL,
                language TEXT NOT NULL,
                last_synced_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS note_pages (
                id TEXT PRIMARY KEY,
                notebook_id TEXT NOT NULL REFERENCES notebooks(id) ON DELETE CASCADE,
                page_index INTEGER NOT NULL,
                external_page_id TEXT NOT NULL,
                content_hash TEXT NOT NULL,
                stroke_count INTEGER NOT NULL DEFAULT 0,
                ocr_markdown TEXT,
                processed_at TEXT NOT NULL,
                UNIQUE (notebook_id, external_page_id)
            );

            CREATE TABLE IF NOT EXISTS concepts (
                id TEXT PRIMARY KEY,
                notebook_id TEXT NOT NULL REFERENCES notebooks(id) ON DELETE CASCADE,
                page_id TEXT REFERENCES note_pages(id) ON DELETE SET NULL,
                title TEXT NOT NULL,
                subject_area TEXT NOT NULL,
                language TEXT NOT NULL,
                summary_latex TEXT NOT NULL,
                importance_score REAL NOT NULL DEFAULT 0.5,
                embedding_json TEXT,
                created_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS cards (
                id TEXT PRIMARY KEY,
                concept_id TEXT NOT NULL REFERENCES concepts(id) ON DELETE CASCADE,
                bridge_concept_id TEXT REFERENCES concepts(id) ON DELETE SET NULL,
                archetype TEXT NOT NULL,
                language TEXT NOT NULL,
                title TEXT NOT NULL,
                prompt_latex TEXT NOT NULL,
                formal_synthesis_latex TEXT NOT NULL,
                atomic_rubric_json TEXT NOT NULL,
                glossary_terms_json TEXT NOT NULL,
                front_svg_path TEXT,
                front_png_path TEXT,
                back_svg_path TEXT,
                back_png_path TEXT,
                graphic_engine TEXT,
                graphic_source_code TEXT,
                status TEXT NOT NULL DEFAULT 'active',
                scheduled_release_date TEXT NOT NULL,
                created_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS fsrs_states (
                card_id TEXT PRIMARY KEY REFERENCES cards(id) ON DELETE CASCADE,
                state_json TEXT NOT NULL,
                due TEXT NOT NULL,
                stability REAL,
                difficulty REAL,
                reps INTEGER NOT NULL DEFAULT 0,
                lapses INTEGER NOT NULL DEFAULT 0,
                last_review TEXT
            );

            CREATE TABLE IF NOT EXISTS review_logs (
                id TEXT PRIMARY KEY,
                card_id TEXT NOT NULL REFERENCES cards(id) ON DELETE CASCADE,
                confidence_level INTEGER NOT NULL,
                rating INTEGER NOT NULL,
                attempt_count INTEGER NOT NULL,
                transcript_text TEXT,
                scratchpad_latex TEXT,
                rubric_evaluation_json TEXT NOT NULL,
                socratic_followup TEXT,
                hypercorrection_triggered INTEGER NOT NULL DEFAULT 0,
                reviewed_at TEXT NOT NULL
            );
            """
        )
        self._conn.commit()

    def upsert_notebook(
        self,
        source_type: str,
        source_path: str,
        title: str,
        subject_area: str,
        language: str,
    ) -> str:
        cur = self._conn.execute("SELECT id FROM notebooks WHERE source_path = ?", (source_path,))
        row = cur.fetchone()
        now = _utc_now()
        if row:
            nb_id = str(row["id"])
            self._conn.execute(
                """
                UPDATE notebooks
                SET title = ?, subject_area = ?, language = ?, last_synced_at = ?
                WHERE id = ?
                """,
                (title, subject_area, language, now, nb_id),
            )
            self._conn.commit()
            return nb_id

        nb_id = str(uuid.uuid4())
        self._conn.execute(
            """
            INSERT INTO notebooks (id, source_type, source_path, title, subject_area, language, last_synced_at)
            VALUES (?, ?, ?, ?, ?, ?, ?)
            """,
            (nb_id, source_type, source_path, title, subject_area, language, now),
        )
        self._conn.commit()
        return nb_id

    def upsert_note_page(
        self,
        notebook_id: str,
        page_index: int,
        external_page_id: str,
        content_hash: str,
        stroke_count: int,
        ocr_markdown: str,
    ) -> str:
        cur = self._conn.execute(
            "SELECT id FROM note_pages WHERE notebook_id = ? AND external_page_id = ?",
            (notebook_id, external_page_id),
        )
        row = cur.fetchone()
        now = _utc_now()
        if row:
            page_id = str(row["id"])
            self._conn.execute(
                """
                UPDATE note_pages
                SET content_hash = ?, stroke_count = ?, ocr_markdown = ?, processed_at = ?
                WHERE id = ?
                """,
                (content_hash, stroke_count, ocr_markdown, now, page_id),
            )
            self._conn.commit()
            return page_id

        page_id = str(uuid.uuid4())
        self._conn.execute(
            """
            INSERT INTO note_pages (id, notebook_id, page_index, external_page_id, content_hash, stroke_count, ocr_markdown, processed_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (page_id, notebook_id, page_index, external_page_id, content_hash, stroke_count, ocr_markdown, now),
        )
        self._conn.commit()
        return page_id

    def insert_concept(
        self,
        notebook_id: str,
        page_id: str | None,
        title: str,
        subject_area: str,
        language: str,
        summary_latex: str,
        importance_score: float,
        embedding: list[float],
    ) -> str:
        cid = str(uuid.uuid4())
        self._conn.execute(
            """
            INSERT INTO concepts (id, notebook_id, page_id, title, subject_area, language, summary_latex, importance_score, embedding_json, created_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                cid,
                notebook_id,
                page_id,
                title,
                subject_area,
                language,
                summary_latex,
                float(importance_score),
                json.dumps(embedding),
                _utc_now(),
            ),
        )
        self._conn.commit()
        return cid

    def find_duplicate_concept(self, embedding: list[float], threshold: float = 0.90) -> dict[str, Any] | None:
        if not embedding:
            return None
        query = np.asarray(embedding, dtype=np.float32)
        rows = self._conn.execute(
            "SELECT id, title, notebook_id, language, summary_latex, embedding_json FROM concepts WHERE embedding_json IS NOT NULL"
        ).fetchall()
        best: tuple[float, dict[str, Any]] | None = None
        for r in rows:
            vec = np.asarray(json.loads(r["embedding_json"]), dtype=np.float32)
            sim = _cosine_similarity(query, vec)
            if sim >= threshold and (best is None or sim > best[0]):
                item = dict(r)
                item["similarity"] = sim
                best = (sim, item)
        return best[1] if best else None

    def find_interleaving_bridge(
        self,
        embedding: list[float],
        exclude_notebook_id: str | None,
        exclude_page_id: str | None = None,
        min_sim: float = 0.62,
        max_sim: float = 0.89,
    ) -> dict[str, Any] | None:
        """Find a semantically related prior concept (preferring a different notebook/subject)."""
        if not embedding:
            return None
        query = np.asarray(embedding, dtype=np.float32)
        rows = self._conn.execute(
            """
            SELECT c.id, c.title, c.notebook_id, c.page_id, c.subject_area, c.language, c.summary_latex, c.embedding_json,
                   n.title AS notebook_title
            FROM concepts c
            JOIN notebooks n ON n.id = c.notebook_id
            WHERE c.embedding_json IS NOT NULL
            """
        ).fetchall()

        cross_nb: list[tuple[float, dict[str, Any]]] = []
        same_nb: list[tuple[float, dict[str, Any]]] = []
        for r in rows:
            if exclude_page_id and r["page_id"] == exclude_page_id:
                continue
            vec = np.asarray(json.loads(r["embedding_json"]), dtype=np.float32)
            sim = _cosine_similarity(query, vec)
            if min_sim <= sim <= max_sim:
                item = dict(r)
                item["similarity"] = sim
                if exclude_notebook_id and r["notebook_id"] != exclude_notebook_id:
                    cross_nb.append((sim, item))
                else:
                    same_nb.append((sim, item))

        pool = cross_nb if cross_nb else same_nb
        if not pool:
            return None
        pool.sort(key=lambda x: x[0], reverse=True)
        return pool[0][1]

    def count_active_cards_released_today(self) -> int:
        today = date.today().isoformat()
        row = self._conn.execute(
            "SELECT COUNT(*) AS n FROM cards WHERE status = 'active' AND scheduled_release_date = ?",
            (today,),
        ).fetchone()
        return int(row["n"]) if row else 0

    def insert_card(self, card: dict[str, Any], initial_fsrs: dict[str, Any]) -> str:
        card_id = card.get("id") or str(uuid.uuid4())
        now = _utc_now()
        today = card.get("scheduled_release_date") or date.today().isoformat()
        self._conn.execute(
            """
            INSERT INTO cards (
                id, concept_id, bridge_concept_id, archetype, language, title,
                prompt_latex, formal_synthesis_latex, atomic_rubric_json, glossary_terms_json,
                front_svg_path, front_png_path, back_svg_path, back_png_path,
                graphic_engine, graphic_source_code, status, scheduled_release_date, created_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                card_id,
                card["concept_id"],
                card.get("bridge_concept_id"),
                card["archetype"],
                card["language"],
                card["title"],
                card["prompt_latex"],
                card["formal_synthesis_latex"],
                json.dumps(card["atomic_rubric"], ensure_ascii=False),
                json.dumps(card.get("glossary_terms", []), ensure_ascii=False),
                card.get("front_svg_path"),
                card.get("front_png_path"),
                card.get("back_svg_path"),
                card.get("back_png_path"),
                card.get("graphic_engine"),
                card.get("graphic_source_code"),
                card.get("status", "active"),
                today,
                now,
            ),
        )
        self._conn.execute(
            """
            INSERT INTO fsrs_states (card_id, state_json, due, stability, difficulty, reps, lapses, last_review)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                card_id,
                json.dumps(initial_fsrs["state_dict"]),
                initial_fsrs["due"],
                initial_fsrs.get("stability"),
                initial_fsrs.get("difficulty"),
                initial_fsrs.get("reps", 0),
                initial_fsrs.get("lapses", 0),
                initial_fsrs.get("last_review"),
            ),
        )
        self._conn.commit()
        return card_id

    def get_card_by_prefix(self, prefix: str) -> dict[str, Any] | None:
        rows = self._conn.execute(
            """
            SELECT c.*, f.state_json, f.due, f.stability, f.difficulty, f.reps, f.lapses, f.last_review,
                   n.subject_area, n.title AS notebook_title
            FROM cards c
            JOIN fsrs_states f ON f.card_id = c.id
            JOIN concepts co ON co.id = c.concept_id
            JOIN notebooks n ON n.id = co.notebook_id
            WHERE c.id LIKE ?
            """,
            (f"{prefix}%",),
        ).fetchall()
        if not rows:
            return None
        if len(rows) > 1:
            raise ValueError(f"Ambiguous card prefix '{prefix}' matched {len(rows)} cards")
        row = dict(rows[0])
        row["atomic_rubric"] = json.loads(row["atomic_rubric_json"])
        row["glossary_terms"] = json.loads(row["glossary_terms_json"])
        row["fsrs_state_dict"] = json.loads(row["state_json"])
        return row

    def list_cards(self) -> list[dict[str, Any]]:
        rows = self._conn.execute(
            """
            SELECT c.*, f.due, f.stability, f.difficulty, f.reps, f.lapses,
                   co.title AS concept_title, n.title AS notebook_title, n.subject_area
            FROM cards c
            JOIN fsrs_states f ON f.card_id = c.id
            JOIN concepts co ON co.id = c.concept_id
            JOIN notebooks n ON n.id = co.notebook_id
            ORDER BY c.created_at DESC
            """
        ).fetchall()
        out: list[dict[str, Any]] = []
        for r in rows:
            d = dict(r)
            d["atomic_rubric"] = json.loads(d["atomic_rubric_json"])
            d["glossary_terms"] = json.loads(d["glossary_terms_json"])
            out.append(d)
        return out

    def update_fsrs_and_log_review(
        self,
        card_id: str,
        new_fsrs: dict[str, Any],
        confidence_level: int,
        rating: int,
        attempt_count: int,
        transcript_text: str,
        scratchpad_latex: str,
        rubric_evaluation: dict[str, Any],
        socratic_followup: str | None,
        hypercorrection_triggered: bool,
    ) -> str:
        log_id = str(uuid.uuid4())
        self._conn.execute(
            """
            UPDATE fsrs_states
            SET state_json = ?, due = ?, stability = ?, difficulty = ?, reps = ?, lapses = ?, last_review = ?
            WHERE card_id = ?
            """,
            (
                json.dumps(new_fsrs["state_dict"]),
                new_fsrs["due"],
                new_fsrs.get("stability"),
                new_fsrs.get("difficulty"),
                new_fsrs.get("reps", 0),
                new_fsrs.get("lapses", 0),
                new_fsrs.get("last_review"),
                card_id,
            ),
        )
        self._conn.execute(
            """
            INSERT INTO review_logs (
                id, card_id, confidence_level, rating, attempt_count,
                transcript_text, scratchpad_latex, rubric_evaluation_json,
                socratic_followup, hypercorrection_triggered, reviewed_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                log_id,
                card_id,
                confidence_level,
                rating,
                attempt_count,
                transcript_text,
                scratchpad_latex,
                json.dumps(rubric_evaluation, ensure_ascii=False),
                socratic_followup,
                1 if hypercorrection_triggered else 0,
                _utc_now(),
            ),
        )
        self._conn.commit()
        return log_id

    def write_page_markdown(
        self,
        notebook_title: str,
        page_index: int,
        language: str,
        subject_area: str,
        clean_md: str,
    ) -> Path:
        slug = _slugify(notebook_title)
        out_path = self.vault_dir / "notes" / slug / f"page_{page_index}.md"
        out_path.parent.mkdir(parents=True, exist_ok=True)
        content = (
            f"---\n"
            f"notebook: {notebook_title}\n"
            f"page_index: {page_index}\n"
            f"language: {language}\n"
            f"subject_area: {subject_area}\n"
            f"---\n\n"
            f"{clean_md.strip()}\n"
        )
        out_path.write_text(content, encoding="utf-8")
        return out_path

    def write_card_markdown(self, card: dict[str, Any]) -> Path:
        day = card.get("scheduled_release_date") or date.today().isoformat()
        out_path = self.vault_dir / "cards" / day / f"{card['id']}.md"
        out_path.parent.mkdir(parents=True, exist_ok=True)
        rubric_lines = "\n".join(
            f"- [{'required' if p.get('required') else 'optional'}] {p['statement']}"
            for p in card["atomic_rubric"].get("propositions", [])
        )
        svg_rel = card.get("back_svg_path") or "none"
        content = (
            f"---\n"
            f"id: {card['id']}\n"
            f"archetype: {card['archetype']}\n"
            f"language: {card['language']}\n"
            f"status: {card.get('status', 'active')}\n"
            f"graphic_engine: {card.get('graphic_engine') or 'none'}\n"
            f"back_svg: {svg_rel}\n"
            f"---\n\n"
            f"# {card['title']}\n\n"
            f"## Prompt\n{card['prompt_latex']}\n\n"
            f"## Formal Synthesis\n{card['formal_synthesis_latex']}\n\n"
            f"## Atomic Rubric\n{rubric_lines}\n"
        )
        out_path.write_text(content, encoding="utf-8")
        return out_path

    def close(self) -> None:
        self._conn.close()
