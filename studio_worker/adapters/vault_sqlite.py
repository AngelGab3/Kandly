"""SQLite VaultRepository encapsulating all persistence queries without external _conn access."""

from __future__ import annotations

import json
import math
import sqlite3
import uuid
from datetime import UTC, date, datetime, timedelta
from pathlib import Path
from typing import Any

from studio_worker.adapters.markdown_mirror import write_card_markdown, write_page_markdown
from studio_worker.adapters.vector_index import (
    find_best_duplicate,
    find_best_interleaving_bridge,
)
from studio_worker.domain.notebook_models import (
    LETTER_LANDSCAPE_HEIGHT,
    LETTER_LANDSCAPE_WIDTH,
    LETTER_PORTRAIT_HEIGHT,
    LETTER_PORTRAIT_WIDTH,
)


def _utc_now() -> str:
    return datetime.now(UTC).isoformat()


class VaultRepository:
    """Encapsulated SQLite repository for notebooks, concepts, cards, FSRS states, and reviews."""

    def __init__(self, vault_dir: Path) -> None:
        self.vault_dir = Path(vault_dir)
        self.vault_dir.mkdir(parents=True, exist_ok=True)
        self.db_path = self.vault_dir / "knowledge.sqlite"
        self._conn = sqlite3.connect(str(self.db_path))
        self._conn.row_factory = sqlite3.Row
        self._conn.execute("PRAGMA journal_mode = WAL;")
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
                hypercorrection_resolved INTEGER NOT NULL DEFAULT 0,
                pre_review_fsrs_json TEXT,
                reviewed_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS notebook_folders (
                id TEXT PRIMARY KEY,
                name TEXT NOT NULL,
                subject_area TEXT NOT NULL DEFAULT 'interdisciplinary',
                cover_color TEXT NOT NULL DEFAULT '#3B82C4',
                include_in_flashcards INTEGER NOT NULL DEFAULT 1,
                sort_order INTEGER NOT NULL DEFAULT 0,
                created_at TEXT NOT NULL,
                updated_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS notebook_ops (
                op_seq INTEGER PRIMARY KEY AUTOINCREMENT,
                client_op_id TEXT NOT NULL UNIQUE,
                notebook_id TEXT NOT NULL REFERENCES notebooks(id) ON DELETE CASCADE,
                page_id TEXT,
                op_type TEXT NOT NULL,
                payload_json TEXT NOT NULL,
                created_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS notebook_objects (
                id TEXT PRIMARY KEY,
                notebook_id TEXT NOT NULL REFERENCES notebooks(id) ON DELETE CASCADE,
                page_id TEXT NOT NULL REFERENCES note_pages(id) ON DELETE CASCADE,
                object_type TEXT NOT NULL,
                x REAL NOT NULL,
                y REAL NOT NULL,
                width REAL NOT NULL,
                height REAL NOT NULL,
                rotation REAL NOT NULL DEFAULT 0.0,
                z_index INTEGER NOT NULL DEFAULT 0,
                data_json TEXT NOT NULL DEFAULT '{}',
                updated_at TEXT NOT NULL
            );

            CREATE INDEX IF NOT EXISTS idx_cards_status_release
                ON cards (status, scheduled_release_date, created_at);
            CREATE INDEX IF NOT EXISTS idx_fsrs_due
                ON fsrs_states (due);
            CREATE INDEX IF NOT EXISTS idx_review_logs_hc_pending
                ON review_logs (hypercorrection_triggered, hypercorrection_resolved, reviewed_at);
            CREATE INDEX IF NOT EXISTS idx_notebook_ops_nb_seq
                ON notebook_ops (notebook_id, op_seq);
            CREATE INDEX IF NOT EXISTS idx_notebook_objects_page
                ON notebook_objects (page_id, z_index);
            """
        )
        self._ensure_column("review_logs", "hypercorrection_resolved", "INTEGER NOT NULL DEFAULT 0")
        self._ensure_column("review_logs", "pre_review_fsrs_json", "TEXT")

        # Kandly Studio notebook extensions (backward-compatible migrations)
        self._ensure_column("notebooks", "folder_id", "TEXT")
        self._ensure_column("notebooks", "folder_name", "TEXT NOT NULL DEFAULT ''")
        self._ensure_column("notebooks", "cover_color", "TEXT NOT NULL DEFAULT '#E65C00'")
        self._ensure_column("notebooks", "cover_style", "TEXT NOT NULL DEFAULT 'classic'")
        self._ensure_column("notebooks", "include_in_flashcards", "INTEGER NOT NULL DEFAULT 1")
        self._ensure_column("notebooks", "structured_doc_markdown", "TEXT NOT NULL DEFAULT ''")
        self._ensure_column("notebooks", "default_template", "TEXT NOT NULL DEFAULT 'dot_grid'")
        self._ensure_column("notebooks", "page_count", "INTEGER NOT NULL DEFAULT 0")
        self._ensure_column("notebooks", "updated_at", "TEXT")

        self._ensure_column("note_pages", "orientation", "TEXT NOT NULL DEFAULT 'portrait'")
        self._ensure_column("note_pages", "template", "TEXT NOT NULL DEFAULT 'dot_grid'")
        self._ensure_column("note_pages", "is_bookmarked", "INTEGER NOT NULL DEFAULT 0")
        self._ensure_column("note_pages", "pdf_asset_path", "TEXT")
        self._ensure_column("note_pages", "pdf_page_index", "INTEGER")
        self._ensure_column("note_pages", "page_width", f"REAL NOT NULL DEFAULT {LETTER_PORTRAIT_WIDTH}")
        self._ensure_column("note_pages", "page_height", f"REAL NOT NULL DEFAULT {LETTER_PORTRAIT_HEIGHT}")
        self._ensure_column("note_pages", "strokes_json", "TEXT NOT NULL DEFAULT '[]'")
        self._ensure_column("note_pages", "audio_asset_path", "TEXT")
        self._ensure_column("note_pages", "audio_duration_ms", "INTEGER NOT NULL DEFAULT 0")
        self._ensure_column("note_pages", "embedding_json", "TEXT")
        self._ensure_column("note_pages", "structured_doc_markdown", "TEXT NOT NULL DEFAULT ''")
        self._ensure_column("note_pages", "updated_at", "TEXT")

        self._ensure_column("concepts", "anchor_bbox_json", "TEXT")
        self._ensure_column("cards", "anchor_page_id", "TEXT")
        self._ensure_column("cards", "anchor_bbox_json", "TEXT")
        self._conn.commit()

    def _ensure_column(self, table: str, column: str, ddl: str) -> None:
        cols = {
            str(r["name"])
            for r in self._conn.execute(f"PRAGMA table_info({table})").fetchall()
        }
        if column not in cols:
            self._conn.execute(f"ALTER TABLE {table} ADD COLUMN {column} {ddl}")

    def upsert_notebook(
        self,
        source_type: str,
        source_path: str,
        title: str,
        subject_area: str,
        language: str,
    ) -> str:
        row = self._conn.execute(
            "SELECT id FROM notebooks WHERE source_path = ?",
            (source_path,),
        ).fetchone()
        now = _utc_now()
        if row:
            nb_id = str(row["id"])
            with self._conn:
                self._conn.execute(
                    """
                    UPDATE notebooks
                    SET title = ?, subject_area = ?, language = ?, last_synced_at = ?
                    WHERE id = ?
                    """,
                    (title, subject_area, language, now, nb_id),
                )
            return nb_id

        nb_id = str(uuid.uuid4())
        with self._conn:
            self._conn.execute(
                """
                INSERT INTO notebooks (id, source_type, source_path, title, subject_area, language, last_synced_at)
                VALUES (?, ?, ?, ?, ?, ?, ?)
                """,
                (nb_id, source_type, source_path, title, subject_area, language, now),
            )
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
        row = self._conn.execute(
            "SELECT id FROM note_pages WHERE notebook_id = ? AND external_page_id = ?",
            (notebook_id, external_page_id),
        ).fetchone()
        now = _utc_now()
        if row:
            page_id = str(row["id"])
            with self._conn:
                self._conn.execute(
                    """
                    UPDATE note_pages
                    SET content_hash = ?, stroke_count = ?, ocr_markdown = ?, processed_at = ?
                    WHERE id = ?
                    """,
                    (content_hash, stroke_count, ocr_markdown, now, page_id),
                )
            return page_id

        page_id = str(uuid.uuid4())
        with self._conn:
            self._conn.execute(
                """
                INSERT INTO note_pages (id, notebook_id, page_index, external_page_id, content_hash, stroke_count, ocr_markdown, processed_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (page_id, notebook_id, page_index, external_page_id, content_hash, stroke_count, ocr_markdown, now),
            )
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
        anchor_bbox: dict[str, float] | None = None,
    ) -> str:
        cid = str(uuid.uuid4())
        with self._conn:
            self._conn.execute(
                """
                INSERT INTO concepts (
                    id, notebook_id, page_id, title, subject_area, language,
                    summary_latex, importance_score, embedding_json, anchor_bbox_json, created_at
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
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
                    json.dumps(anchor_bbox) if anchor_bbox is not None else None,
                    _utc_now(),
                ),
            )
        return cid

    def update_concept_embedding(self, concept_id: str, embedding: list[float]) -> None:
        with self._conn:
            self._conn.execute(
                "UPDATE concepts SET embedding_json = ? WHERE id = ?",
                (json.dumps(embedding), concept_id),
            )

    def find_duplicate_concept(self, embedding: list[float], threshold: float = 0.90) -> dict[str, Any] | None:
        rows = self._conn.execute(
            "SELECT id, title, notebook_id, language, summary_latex, embedding_json FROM concepts WHERE embedding_json IS NOT NULL"
        ).fetchall()
        return find_best_duplicate(embedding, (dict(r) for r in rows), threshold=threshold)

    def find_interleaving_bridge(
        self,
        embedding: list[float],
        exclude_notebook_id: str | None,
        exclude_page_id: str | None = None,
        min_sim: float = 0.62,
        max_sim: float = 0.89,
    ) -> dict[str, Any] | None:
        rows = self._conn.execute(
            """
            SELECT c.id, c.title, c.notebook_id, c.page_id, c.subject_area, c.language, c.summary_latex, c.embedding_json,
                   n.title AS notebook_title
            FROM concepts c
            JOIN notebooks n ON n.id = c.notebook_id
            WHERE c.embedding_json IS NOT NULL
            """
        ).fetchall()
        return find_best_interleaving_bridge(
            embedding=embedding,
            candidates=(dict(r) for r in rows),
            exclude_notebook_id=exclude_notebook_id,
            exclude_page_id=exclude_page_id,
            min_sim=min_sim,
            max_sim=max_sim,
        )

    def count_active_cards_released_today(self) -> int:
        today = date.today().isoformat()
        row = self._conn.execute(
            "SELECT COUNT(*) AS n FROM cards WHERE status = 'active' AND scheduled_release_date = ?",
            (today,),
        ).fetchone()
        return int(row["n"]) if row else 0

    def insert_card(self, card: dict[str, Any], initial_fsrs: dict[str, Any]) -> str:
        card_id = str(card.get("id") or uuid.uuid4())
        now = _utc_now()
        today = str(card.get("scheduled_release_date") or date.today().isoformat())
        anchor_bbox = card.get("anchor_bbox_json")
        anchor_bbox_str = (
            json.dumps(anchor_bbox)
            if isinstance(anchor_bbox, dict)
            else (str(anchor_bbox) if anchor_bbox else None)
        )
        with self._conn:
            self._conn.execute(
                """
                INSERT INTO cards (
                    id, concept_id, bridge_concept_id, archetype, language, title,
                    prompt_latex, formal_synthesis_latex, atomic_rubric_json, glossary_terms_json,
                    front_svg_path, front_png_path, back_svg_path, back_png_path,
                    graphic_engine, graphic_source_code, status, scheduled_release_date,
                    anchor_page_id, anchor_bbox_json, created_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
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
                    card.get("anchor_page_id"),
                    anchor_bbox_str,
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
        return card_id

    def upsert_synced_cards(self, cards: list[dict[str, Any]]) -> dict[str, Any]:
        """Idempotently persist flashcards generated offline/on-iPad into the Mac vault."""
        from studio_worker.domain.fsrs import create_initial_fsrs_state

        synced_ids: list[str] = []
        skipped_count = 0
        today = date.today().isoformat()
        now_iso = _utc_now()

        for raw in cards:
            cid = str(raw.get("id") or "").strip()
            title = str(raw.get("title") or "").strip()
            if not cid or not title:
                skipped_count += 1
                continue

            existing = self._conn.execute(
                "SELECT id FROM cards WHERE id = ?",
                (cid,),
            ).fetchone()
            if existing is not None:
                skipped_count += 1
                continue

            subject = str(raw.get("subject_area") or "").strip()
            language = str(raw.get("language") or "es").strip() or "es"
            nb_id_raw = str(raw.get("notebook_id") or "").strip()
            nb_title = str(raw.get("notebook_title") or "").strip() or "Cuaderno sincronizado"

            nb_id: str | None = None
            if nb_id_raw:
                nb_row = self._conn.execute(
                    "SELECT id FROM notebooks WHERE id = ?",
                    (nb_id_raw,),
                ).fetchone()
                if nb_row is not None:
                    nb_id = str(nb_row["id"])
            if nb_id is None:
                nb_row = self._conn.execute(
                    "SELECT id FROM notebooks WHERE title = ? ORDER BY updated_at DESC LIMIT 1",
                    (nb_title,),
                ).fetchone()
                if nb_row is not None:
                    nb_id = str(nb_row["id"])
                else:
                    created_nb = self.create_studio_notebook(
                        title=nb_title,
                        subject_area=subject,
                        language=language,
                        notebook_id=nb_id_raw or None,
                    )
                    nb_id = str(created_nb["id"])

            concept_row = self._conn.execute(
                "SELECT id FROM concepts WHERE notebook_id = ? AND title = ? LIMIT 1",
                (nb_id, title),
            ).fetchone()
            if concept_row is not None:
                concept_id = str(concept_row["id"])
            else:
                concept_id = self.insert_concept(
                    notebook_id=nb_id,
                    page_id=str(raw["page_id"]) if raw.get("page_id") else None,
                    title=title,
                    subject_area=subject,
                    language=language,
                    summary_latex=str(raw.get("formal_synthesis_latex") or title),
                    importance_score=0.75,
                    embedding=[],
                )

            initial_fsrs = create_initial_fsrs_state()
            due_val = str(raw.get("due") or "").strip() or initial_fsrs["due"]
            initial_fsrs["due"] = due_val
            if raw.get("stability") is not None:
                initial_fsrs["stability"] = float(raw["stability"])
            if raw.get("difficulty") is not None:
                initial_fsrs["difficulty"] = float(raw["difficulty"])
            if raw.get("reps") is not None:
                initial_fsrs["reps"] = int(raw["reps"])
            if raw.get("lapses") is not None:
                initial_fsrs["lapses"] = int(raw["lapses"])

            archetype = str(raw.get("archetype") or "oral_synthesis").strip() or "oral_synthesis"
            status = str(raw.get("status") or "active").strip() or "active"
            self.insert_card(
                {
                    "id": cid,
                    "concept_id": concept_id,
                    "archetype": archetype,
                    "language": language,
                    "title": title,
                    "prompt_latex": str(raw.get("prompt_latex") or title),
                    "formal_synthesis_latex": str(raw.get("formal_synthesis_latex") or ""),
                    "atomic_rubric": raw.get("atomic_rubric") or {"propositions": []},
                    "glossary_terms": [str(g) for g in (raw.get("glossary_terms") or [])],
                    "status": status,
                    "scheduled_release_date": today,
                    "anchor_page_id": str(raw["page_id"]) if raw.get("page_id") else None,
                    "created_at": now_iso,
                },
                initial_fsrs,
            )
            synced_ids.append(cid)

        return {
            "synced_count": len(synced_ids),
            "skipped_count": skipped_count,
            "card_ids": synced_ids,
        }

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

    def list_cards(
        self,
        status: str | None = None,
        subject_area: str | None = None,
    ) -> list[dict[str, Any]]:
        clauses: list[str] = []
        params: list[Any] = []
        if status:
            clauses.append("c.status = ?")
            params.append(status)
        if subject_area:
            clauses.append("n.subject_area = ?")
            params.append(subject_area)
        where_sql = f"WHERE {' AND '.join(clauses)}" if clauses else ""
        rows = self._conn.execute(
            f"""
            SELECT c.*, f.due, f.stability, f.difficulty, f.reps, f.lapses,
                   co.title AS concept_title, co.notebook_id AS notebook_id,
                   COALESCE(c.anchor_page_id, co.page_id) AS page_id,
                   np.page_index AS page_index,
                   n.title AS notebook_title, n.subject_area
            FROM cards c
            JOIN fsrs_states f ON f.card_id = c.id
            JOIN concepts co ON co.id = c.concept_id
            JOIN notebooks n ON n.id = co.notebook_id
            LEFT JOIN note_pages np ON np.id = COALESCE(c.anchor_page_id, co.page_id)
            {where_sql}
            ORDER BY c.created_at DESC
            """,
            params,
        ).fetchall()
        out: list[dict[str, Any]] = []
        for r in rows:
            d = dict(r)
            d["atomic_rubric"] = json.loads(d["atomic_rubric_json"])
            d["glossary_terms"] = json.loads(d["glossary_terms_json"])
            raw_bbox = d.get("anchor_bbox_json")
            if isinstance(raw_bbox, str) and raw_bbox.strip():
                try:
                    d["anchor_bbox_json"] = json.loads(raw_bbox)
                except Exception:
                    d["anchor_bbox_json"] = None
            else:
                d["anchor_bbox_json"] = None
            out.append(d)
        return out

    def list_due_cards(self, as_of_iso: str | None = None) -> list[dict[str, Any]]:
        cutoff = as_of_iso or _utc_now()
        today = date.today().isoformat()
        rows = self._conn.execute(
            """
            SELECT c.*, f.due, f.stability, f.difficulty, f.reps, f.lapses,
                   co.title AS concept_title, co.notebook_id AS notebook_id,
                   COALESCE(c.anchor_page_id, co.page_id) AS page_id,
                   np.page_index AS page_index,
                   n.title AS notebook_title, n.subject_area
            FROM cards c
            JOIN fsrs_states f ON f.card_id = c.id
            JOIN concepts co ON co.id = c.concept_id
            JOIN notebooks n ON n.id = co.notebook_id
            LEFT JOIN note_pages np ON np.id = COALESCE(c.anchor_page_id, co.page_id)
            WHERE c.status = 'active'
              AND c.scheduled_release_date <= ?
              AND f.due <= ?
            ORDER BY f.due ASC, c.created_at ASC
            """,
            (today, cutoff),
        ).fetchall()
        out: list[dict[str, Any]] = []
        for r in rows:
            d = dict(r)
            d["atomic_rubric"] = json.loads(d["atomic_rubric_json"])
            d["glossary_terms"] = json.loads(d["glossary_terms_json"])
            raw_bbox = d.get("anchor_bbox_json")
            if isinstance(raw_bbox, str) and raw_bbox.strip():
                try:
                    d["anchor_bbox_json"] = json.loads(raw_bbox)
                except Exception:
                    d["anchor_bbox_json"] = None
            else:
                d["anchor_bbox_json"] = None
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
        pre_review_fsrs: dict[str, Any] | None = None,
        reviewed_at: str | None = None,
    ) -> str:
        log_id = str(uuid.uuid4())
        ts = reviewed_at or new_fsrs.get("last_review") or _utc_now()
        with self._conn:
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
                    socratic_followup, hypercorrection_triggered, pre_review_fsrs_json, reviewed_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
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
                    json.dumps(pre_review_fsrs) if pre_review_fsrs is not None else None,
                    ts,
                ),
            )
        return log_id

    def update_fsrs_only(self, card_id: str, new_fsrs: dict[str, Any]) -> None:
        with self._conn:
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

    def get_latest_review_log(
        self,
        card_id: str,
        review_log_id: str | None = None,
    ) -> dict[str, Any] | None:
        if review_log_id:
            row = self._conn.execute(
                "SELECT * FROM review_logs WHERE id = ? AND card_id = ?",
                (review_log_id, card_id),
            ).fetchone()
        else:
            row = self._conn.execute(
                "SELECT * FROM review_logs WHERE card_id = ? ORDER BY reviewed_at DESC LIMIT 1",
                (card_id,),
            ).fetchone()
        return dict(row) if row is not None else None

    def update_review_log_rating(
        self,
        review_log_id: str,
        new_fsrs: dict[str, Any],
        card_id: str,
        rating: int,
        hypercorrection_triggered: bool,
    ) -> None:
        with self._conn:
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
                UPDATE review_logs
                SET rating = ?, hypercorrection_triggered = ?
                WHERE id = ?
                """,
                (rating, 1 if hypercorrection_triggered else 0, review_log_id),
            )

    def write_page_markdown(
        self,
        notebook_title: str,
        page_index: int,
        language: str,
        subject_area: str,
        clean_md: str,
    ) -> Path:
        return write_page_markdown(
            self.vault_dir, notebook_title, page_index, language, subject_area, clean_md
        )

    def write_card_markdown(self, card: dict[str, Any]) -> Path:
        return write_card_markdown(self.vault_dir, card)

    def get_pending_hypercorrections(self) -> list[dict[str, Any]]:
        rows = self._conn.execute(
            """
            SELECT rl.id AS review_log_id, rl.card_id, rl.confidence_level, rl.rating,
                   rl.transcript_text, rl.scratchpad_latex, rl.rubric_evaluation_json,
                   rl.reviewed_at,
                   c.concept_id, c.language, c.title AS card_title,
                   c.prompt_latex, c.formal_synthesis_latex, c.glossary_terms_json,
                   co.subject_area, co.notebook_id, n.title AS notebook_title
            FROM review_logs rl
            JOIN cards c ON c.id = rl.card_id
            JOIN concepts co ON co.id = c.concept_id
            JOIN notebooks n ON n.id = co.notebook_id
            WHERE rl.hypercorrection_triggered = 1
              AND rl.hypercorrection_resolved = 0
            ORDER BY rl.reviewed_at ASC
            """
        ).fetchall()
        out: list[dict[str, Any]] = []
        for r in rows:
            d = dict(r)
            d["rubric_evaluation"] = json.loads(d["rubric_evaluation_json"])
            d["glossary_terms"] = json.loads(d["glossary_terms_json"])
            out.append(d)
        return out

    def mark_hypercorrection_resolved(self, review_log_id: str) -> None:
        with self._conn:
            self._conn.execute(
                "UPDATE review_logs SET hypercorrection_resolved = 1 WHERE id = ?",
                (review_log_id,),
            )

    def promote_backlog_cards(self, max_to_promote: int) -> list[str]:
        if max_to_promote <= 0:
            return []
        today = date.today().isoformat()
        rows = self._conn.execute(
            """
            SELECT c.id
            FROM cards c
            JOIN concepts co ON co.id = c.concept_id
            WHERE c.status = 'backlog'
            ORDER BY co.importance_score DESC, c.created_at ASC
            LIMIT ?
            """,
            (max_to_promote,),
        ).fetchall()
        promoted: list[str] = [str(r["id"]) for r in rows]
        if promoted:
            placeholders = ",".join("?" for _ in promoted)
            with self._conn:
                self._conn.execute(
                    f"UPDATE cards SET status = 'active', scheduled_release_date = ? WHERE id IN ({placeholders})",
                    [today, *promoted],
                )
        return promoted

    def _compute_streak_days(self) -> int:
        rows = self._conn.execute(
            "SELECT DISTINCT substr(reviewed_at, 1, 10) AS day FROM review_logs ORDER BY day DESC"
        ).fetchall()
        days = {str(r["day"]) for r in rows if r["day"]}
        if not days:
            return 0
        cursor = date.today()
        if cursor.isoformat() not in days:
            cursor = cursor - timedelta(days=1)
        streak = 0
        while cursor.isoformat() in days:
            streak += 1
            cursor = cursor - timedelta(days=1)
        return streak

    def get_home_metrics(self) -> dict[str, Any]:
        stats = self.get_daily_digest_stats()
        due_cards = self.list_due_cards()

        # Metacognitive calibration matrix: confidence {1,2,3} x {recalled (rating>=3), missed (rating<=2)}
        matrix: dict[str, dict[str, int]] = {
            "1": {"recalled": 0, "missed": 0},
            "2": {"recalled": 0, "missed": 0},
            "3": {"recalled": 0, "missed": 0},
        }
        for r in self._conn.execute("SELECT confidence_level, rating FROM review_logs").fetchall():
            ckey = str(int(r["confidence_level"]))
            if ckey in matrix:
                if int(r["rating"]) >= 3:
                    matrix[ckey]["recalled"] += 1
                else:
                    matrix[ckey]["missed"] += 1

        c3_total = matrix["3"]["recalled"] + matrix["3"]["missed"]
        c3_acc = round(matrix["3"]["recalled"] / c3_total, 4) if c3_total > 0 else None

        now_iso = _utc_now()
        subj_rows = self._conn.execute(
            """
            SELECT n.subject_area,
                   COUNT(*) AS total_cards,
                   SUM(CASE WHEN f.due <= ? THEN 1 ELSE 0 END) AS due_cards,
                   AVG(COALESCE(f.stability, 0.0)) AS avg_stability
            FROM cards c
            JOIN fsrs_states f ON f.card_id = c.id
            JOIN concepts co ON co.id = c.concept_id
            JOIN notebooks n ON n.id = co.notebook_id
            WHERE c.status = 'active'
            GROUP BY n.subject_area
            ORDER BY total_cards DESC
            """,
            (now_iso,),
        ).fetchall()

        return {
            "due_count": len(due_cards),
            "active_total": stats["active_cards_total"],
            "backlog_count": stats["backlog_count"],
            "released_today_count": stats["released_today_count"],
            "streak_days": self._compute_streak_days(),
            "calibration_accuracy_c3": c3_acc,
            "calibration_c3_total": c3_total,
            "pending_hypercorrections": stats["pending_hypercorrections"],
            "next_due_card": due_cards[0] if due_cards else None,
            "subject_breakdown": [
                {
                    "subject_area": str(sr["subject_area"]),
                    "total_cards": int(sr["total_cards"]),
                    "due_cards": int(sr["due_cards"] or 0),
                    "avg_stability": round(float(sr["avg_stability"] or 0.0), 3),
                }
                for sr in subj_rows
            ],
            "calibration_matrix": matrix,
        }

    def get_desktop_flashcards_today(self, limit: int = 5) -> dict[str, Any]:
        local_now = datetime.now().astimezone()
        local_start = local_now.replace(hour=0, minute=0, second=0, microsecond=0)
        start_utc = local_start.astimezone(UTC).isoformat()
        end_utc = (local_start + timedelta(days=1)).astimezone(UTC).isoformat()

        reviewed_rows = self._conn.execute(
            """
            SELECT rl.card_id, rl.rating, rl.reviewed_at, rl.hypercorrection_triggered,
                   c.title, n.subject_area
            FROM review_logs rl
            JOIN cards c ON c.id = rl.card_id
            JOIN concepts co ON co.id = c.concept_id
            JOIN notebooks n ON n.id = co.notebook_id
            WHERE rl.reviewed_at >= ? AND rl.reviewed_at < ?
            ORDER BY rl.reviewed_at DESC
            """,
            (start_utc, end_utc),
        ).fetchall()

        ratings_today = {"again": 0, "hard": 0, "good": 0, "easy": 0}
        unique_ids: set[str] = set()
        reviewed_items: list[dict[str, Any]] = []
        for r in reviewed_rows:
            cid = str(r["card_id"])
            unique_ids.add(cid)
            rating = int(r["rating"])
            if rating == 1:
                ratings_today["again"] += 1
            elif rating == 2:
                ratings_today["hard"] += 1
            elif rating == 3:
                ratings_today["good"] += 1
            elif rating == 4:
                ratings_today["easy"] += 1
            if len(reviewed_items) < limit:
                reviewed_items.append(
                    {
                        "card_id": cid,
                        "title": str(r["title"]),
                        "subject_area": str(r["subject_area"] or ""),
                        "rating": rating,
                        "reviewed_at": str(r["reviewed_at"] or ""),
                        "hypercorrection_triggered": bool(r["hypercorrection_triggered"]),
                    }
                )

        hc_rows = self._conn.execute(
            """
            SELECT DISTINCT card_id FROM review_logs
            WHERE hypercorrection_triggered = 1 AND hypercorrection_resolved = 0
            """
        ).fetchall()
        pending_hc_ids = {str(r["card_id"]) for r in hc_rows}

        due_cards_all = self.list_due_cards()
        stats = self.get_daily_digest_stats()

        due_items = [
            {
                "id": str(c["id"]),
                "title": str(c["title"]),
                "subject_area": str(c.get("subject_area") or ""),
                "notebook_title": str(c.get("notebook_title") or ""),
                "archetype": str(c.get("archetype") or ""),
                "reps": int(c.get("reps") or 0),
                "lapses": int(c.get("lapses") or 0),
                "is_hypercorrection": str(c["id"]) in pending_hc_ids,
            }
            for c in due_cards_all[:limit]
        ]

        return {
            "due_today": len(due_cards_all),
            "reviewed_today": len(reviewed_rows),
            "unique_reviewed_today": len(unique_ids),
            "active_total": int(stats["active_cards_total"]),
            "streak_days": self._compute_streak_days(),
            "pending_hypercorrections": int(stats["pending_hypercorrections"]),
            "ratings_today": ratings_today,
            "due_cards": due_items,
            "reviewed_today_items": reviewed_items,
        }

    def get_daily_digest_stats(self) -> dict[str, Any]:
        now_iso = _utc_now()
        today = date.today().isoformat()
        due_row = self._conn.execute(
            """
            SELECT COUNT(*) AS n
            FROM cards c
            JOIN fsrs_states f ON f.card_id = c.id
            WHERE c.status = 'active' AND f.due <= ?
            """,
            (now_iso,),
        ).fetchone()
        today_row = self._conn.execute(
            "SELECT COUNT(*) AS n FROM cards WHERE status = 'active' AND scheduled_release_date = ?",
            (today,),
        ).fetchone()
        backlog_row = self._conn.execute(
            "SELECT COUNT(*) AS n FROM cards WHERE status = 'backlog'"
        ).fetchone()
        pending_hc_row = self._conn.execute(
            """
            SELECT COUNT(*) AS n FROM review_logs
            WHERE hypercorrection_triggered = 1 AND hypercorrection_resolved = 0
            """
        ).fetchone()

        cards = [
            {
                "id": c["id"],
                "title": c["title"],
                "archetype": c["archetype"],
                "language": c["language"],
                "subject_area": c["subject_area"],
                "notebook_title": c["notebook_title"],
                "has_svg": bool(c.get("back_svg_path") and Path(str(c["back_svg_path"])).exists()),
                "back_png_path": c.get("back_png_path"),
                "back_svg_path": c.get("back_svg_path"),
                "due": c["due"],
            }
            for c in self.list_cards(status="active")
        ]
        return {
            "date": today,
            "due_count": int(due_row["n"]) if due_row else 0,
            "released_today_count": int(today_row["n"]) if today_row else 0,
            "backlog_count": int(backlog_row["n"]) if backlog_row else 0,
            "pending_hypercorrections": int(pending_hc_row["n"]) if pending_hc_row else 0,
            "active_cards_total": len(cards),
            "cards": cards,
        }

    def fetch_sync_snapshot(self) -> dict[str, list[dict[str, Any]]]:
        """Return plain dict lists of all vault tables for Supabase sync."""
        return {
            "notebooks": [dict(r) for r in self._conn.execute("SELECT * FROM notebooks").fetchall()],
            "note_pages": [dict(r) for r in self._conn.execute("SELECT * FROM note_pages").fetchall()],
            "concepts": [dict(r) for r in self._conn.execute("SELECT * FROM concepts").fetchall()],
            "cards": [dict(r) for r in self._conn.execute("SELECT * FROM cards").fetchall()],
            "fsrs_states": [dict(r) for r in self._conn.execute("SELECT * FROM fsrs_states").fetchall()],
            "review_logs": [dict(r) for r in self._conn.execute("SELECT * FROM review_logs").fetchall()],
            "notebook_objects": [
                dict(r) for r in self._conn.execute("SELECT * FROM notebook_objects").fetchall()
            ],
            "notebook_ops": [
                dict(r) for r in self._conn.execute("SELECT * FROM notebook_ops ORDER BY op_seq ASC").fetchall()
            ],
        }

    def apply_remote_fsrs_if_newer(self, remote_state: dict[str, Any]) -> bool:
        """Update local FSRS state only when remote state has strictly higher progress."""
        card_id = str(remote_state["card_id"])
        row = self._conn.execute(
            "SELECT reps, last_review FROM fsrs_states WHERE card_id = ?",
            (card_id,),
        ).fetchone()
        if row is None:
            return False

        local_reps = int(row["reps"])
        remote_reps = int(remote_state.get("reps", 0))
        local_last = str(row["last_review"] or "")
        remote_last = str(remote_state.get("last_review") or "")

        is_newer = (remote_reps > local_reps) or (
            remote_reps == local_reps and remote_last > local_last
        )
        if not is_newer:
            return False

        with self._conn:
            self._conn.execute(
                """
                UPDATE fsrs_states
                SET state_json = ?, due = ?, stability = ?, difficulty = ?, reps = ?, lapses = ?, last_review = ?
                WHERE card_id = ?
                """,
                (
                    json.dumps(remote_state.get("state_json", {})),
                    remote_state["due"],
                    remote_state.get("stability"),
                    remote_state.get("difficulty"),
                    remote_reps,
                    int(remote_state.get("lapses", 0)),
                    remote_state.get("last_review"),
                    card_id,
                ),
            )
        return True

    def sync_remote_review_log(self, lg: dict[str, Any]) -> str:
        """Insert absent remote review log or reconcile rating/hypercorrection updates."""
        log_id = str(lg["id"])
        existing = self._conn.execute(
            "SELECT rating, hypercorrection_triggered, hypercorrection_resolved FROM review_logs WHERE id = ?",
            (log_id,),
        ).fetchone()
        if existing is not None:
            resolved = bool(existing["hypercorrection_resolved"]) or bool(
                lg.get("hypercorrection_resolved")
            )
            rating = int(lg.get("rating", existing["rating"]))
            hc_trig = 1 if lg.get("hypercorrection_triggered") else 0
            if (
                int(existing["hypercorrection_resolved"]) != (1 if resolved else 0)
                or int(existing["rating"]) != rating
                or int(existing["hypercorrection_triggered"]) != hc_trig
            ):
                with self._conn:
                    self._conn.execute(
                        """
                        UPDATE review_logs
                        SET rating = ?, hypercorrection_triggered = ?, hypercorrection_resolved = ?
                        WHERE id = ?
                        """,
                        (rating, hc_trig, 1 if resolved else 0, log_id),
                    )
                return "updated"
            return "unchanged"

        pre_fsrs = lg.get("pre_review_fsrs_json")
        with self._conn:
            self._conn.execute(
                """
                INSERT INTO review_logs (
                    id, card_id, confidence_level, rating, attempt_count,
                    transcript_text, scratchpad_latex, rubric_evaluation_json,
                    socratic_followup, hypercorrection_triggered, hypercorrection_resolved,
                    pre_review_fsrs_json, reviewed_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    log_id,
                    lg["card_id"],
                    int(lg["confidence_level"]),
                    int(lg["rating"]),
                    int(lg["attempt_count"]),
                    lg.get("transcript_text") or "",
                    lg.get("scratchpad_latex") or "",
                    json.dumps(lg.get("rubric_evaluation", {}), ensure_ascii=False),
                    lg.get("socratic_followup"),
                    1 if lg.get("hypercorrection_triggered") else 0,
                    1 if lg.get("hypercorrection_resolved") else 0,
                    json.dumps(pre_fsrs) if pre_fsrs is not None else None,
                    lg["reviewed_at"],
                ),
            )
        return "inserted"

    # ------------------------------------------------------------------
    # Kandly Studio: Native US Letter Notebooks, Delta Ops & Anchors
    # ------------------------------------------------------------------

    def create_studio_notebook(
        self,
        title: str,
        subject_area: str = "mathematics",
        language: str = "es",
        source_type: str = "kandly_native",
        source_path: str | None = None,
        folder_id: str | None = None,
        folder_name: str = "",
        cover_color: str = "#E65C00",
        cover_style: str = "classic",
        include_in_flashcards: bool = True,
        default_template: str = "dot_grid",
        initial_pages: int = 1,
        orientation: str = "portrait",
        notebook_id: str | None = None,
        initial_page_ids: list[str] | None = None,
    ) -> dict[str, Any]:
        nb_id = notebook_id or str(uuid.uuid4())
        existing_doc = self.get_studio_notebook(nb_id)
        if existing_doc is not None:
            return existing_doc

        resolved_source = source_path or f"kandly://{nb_id}"
        now = _utc_now()
        page_w = LETTER_LANDSCAPE_WIDTH if orientation == "landscape" else LETTER_PORTRAIT_WIDTH
        page_h = LETTER_LANDSCAPE_HEIGHT if orientation == "landscape" else LETTER_PORTRAIT_HEIGHT
        page_count_target = max(len(initial_page_ids or []), max(0, initial_pages))

        with self._conn:
            self._conn.execute(
                """
                INSERT INTO notebooks (
                    id, source_type, source_path, title, subject_area, language,
                    folder_id, folder_name, cover_color, cover_style, include_in_flashcards,
                    default_template, page_count, last_synced_at, updated_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    nb_id,
                    source_type,
                    resolved_source,
                    title,
                    subject_area,
                    language,
                    folder_id,
                    folder_name,
                    cover_color,
                    cover_style,
                    1 if include_in_flashcards else 0,
                    default_template,
                    page_count_target,
                    now,
                    now,
                ),
            )
            for idx in range(page_count_target):
                pid = (
                    initial_page_ids[idx]
                    if initial_page_ids and idx < len(initial_page_ids) and initial_page_ids[idx]
                    else str(uuid.uuid4())
                )
                self._conn.execute(
                    """
                    INSERT INTO note_pages (
                        id, notebook_id, page_index, external_page_id, content_hash,
                        stroke_count, ocr_markdown, processed_at,
                        orientation, template, is_bookmarked, page_width, page_height,
                        strokes_json, updated_at
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    (
                        pid,
                        nb_id,
                        idx,
                        pid,
                        f"init_{pid}",
                        0,
                        "",
                        now,
                        orientation,
                        default_template,
                        0,
                        page_w,
                        page_h,
                        "[]",
                        now,
                    ),
                )
        doc = self.get_studio_notebook(nb_id)
        assert doc is not None
        return doc

    def list_studio_notebooks(self, subject_area: str | None = None) -> list[dict[str, Any]]:
        if subject_area:
            rows = self._conn.execute(
                """
                SELECT n.*,
                       (SELECT COUNT(*) FROM note_pages p WHERE p.notebook_id = n.id) AS actual_pages
                FROM notebooks n
                WHERE n.subject_area = ?
                ORDER BY COALESCE(n.updated_at, n.last_synced_at) DESC
                """,
                (subject_area,),
            ).fetchall()
        else:
            rows = self._conn.execute(
                """
                SELECT n.*,
                       (SELECT COUNT(*) FROM note_pages p WHERE p.notebook_id = n.id) AS actual_pages
                FROM notebooks n
                ORDER BY COALESCE(n.updated_at, n.last_synced_at) DESC
                """
            ).fetchall()

        out: list[dict[str, Any]] = []
        for r in rows:
            d = dict(r)
            out.append(
                {
                    "id": str(d["id"]),
                    "title": str(d["title"]),
                    "subject_area": str(d["subject_area"]),
                    "language": str(d["language"]),
                    "source_type": str(d["source_type"]),
                    "source_path": str(d["source_path"]),
                    "folder_id": d.get("folder_id"),
                    "folder_name": str(d.get("folder_name") or ""),
                    "cover_color": str(d.get("cover_color") or "#E65C00"),
                    "cover_style": str(d.get("cover_style") or "classic"),
                    "include_in_flashcards": bool(
                        d.get("include_in_flashcards")
                        if d.get("include_in_flashcards") is not None
                        else 1
                    ),
                    "structured_doc_markdown": str(d.get("structured_doc_markdown") or ""),
                    "default_template": str(d.get("default_template") or "dot_grid"),
                    "page_count": int(d.get("actual_pages") or d.get("page_count") or 0),
                    "updated_at": str(d.get("updated_at") or d.get("last_synced_at") or ""),
                }
            )
        return out

    def get_studio_notebook(self, notebook_id: str) -> dict[str, Any] | None:
        nb_row = self._conn.execute(
            "SELECT * FROM notebooks WHERE id = ?",
            (notebook_id,),
        ).fetchone()
        if nb_row is None:
            return None
        nb = dict(nb_row)

        page_rows = self._conn.execute(
            "SELECT * FROM note_pages WHERE notebook_id = ? ORDER BY page_index ASC",
            (notebook_id,),
        ).fetchall()

        obj_rows = self._conn.execute(
            "SELECT * FROM notebook_objects WHERE notebook_id = ? ORDER BY z_index ASC, id ASC",
            (notebook_id,),
        ).fetchall()
        objs_by_page: dict[str, list[dict[str, Any]]] = {}
        for ob in obj_rows:
            od = dict(ob)
            objs_by_page.setdefault(str(od["page_id"]), []).append(
                {
                    "id": str(od["id"]),
                    "page_id": str(od["page_id"]),
                    "object_type": str(od["object_type"]),
                    "x": float(od["x"]),
                    "y": float(od["y"]),
                    "width": float(od["width"]),
                    "height": float(od["height"]),
                    "rotation": float(od.get("rotation") or 0.0),
                    "z_index": int(od.get("z_index") or 0),
                    "data": json.loads(str(od.get("data_json") or "{}")),
                }
            )

        pages: list[dict[str, Any]] = []
        for pr in page_rows:
            pd = dict(pr)
            pid = str(pd["id"])
            raw_strokes = pd.get("strokes_json") or "[]"
            try:
                strokes = json.loads(str(raw_strokes))
            except Exception:
                strokes = []
            pages.append(
                {
                    "id": pid,
                    "notebook_id": notebook_id,
                    "page_index": int(pd["page_index"]),
                    "orientation": str(pd.get("orientation") or "portrait"),
                    "template": str(pd.get("template") or "dot_grid"),
                    "is_bookmarked": bool(pd.get("is_bookmarked") or 0),
                    "pdf_asset_path": pd.get("pdf_asset_path"),
                    "pdf_page_index": pd.get("pdf_page_index"),
                    "page_width": float(pd.get("page_width") or LETTER_PORTRAIT_WIDTH),
                    "page_height": float(pd.get("page_height") or LETTER_PORTRAIT_HEIGHT),
                    "audio_asset_path": pd.get("audio_asset_path"),
                    "audio_duration_ms": int(pd.get("audio_duration_ms") or 0),
                    "ocr_markdown": str(pd.get("ocr_markdown") or ""),
                    "structured_doc_markdown": str(pd.get("structured_doc_markdown") or ""),
                    "strokes": strokes if isinstance(strokes, list) else [],
                    "objects": objs_by_page.get(pid, []),
                    "updated_at": str(pd.get("updated_at") or pd.get("processed_at") or ""),
                }
            )

        seq_row = self._conn.execute(
            "SELECT COALESCE(MAX(op_seq), 0) AS seq FROM notebook_ops WHERE notebook_id = ?",
            (notebook_id,),
        ).fetchone()
        latest_seq = int(seq_row["seq"]) if seq_row else 0

        return {
            "id": str(nb["id"]),
            "title": str(nb["title"]),
            "subject_area": str(nb["subject_area"]),
            "language": str(nb["language"]),
            "source_type": str(nb["source_type"]),
            "source_path": str(nb["source_path"]),
            "folder_id": nb.get("folder_id"),
            "folder_name": str(nb.get("folder_name") or ""),
            "cover_color": str(nb.get("cover_color") or "#E65C00"),
            "cover_style": str(nb.get("cover_style") or "classic"),
            "include_in_flashcards": bool(
                nb.get("include_in_flashcards")
                if nb.get("include_in_flashcards") is not None
                else 1
            ),
            "structured_doc_markdown": str(nb.get("structured_doc_markdown") or ""),
            "default_template": str(nb.get("default_template") or "dot_grid"),
            "page_count": len(pages),
            "updated_at": str(nb.get("updated_at") or nb.get("last_synced_at") or ""),
            "pages": pages,
            "latest_op_seq": latest_seq,
        }

    def list_folders(self) -> list[dict[str, Any]]:
        rows = self._conn.execute(
            """
            SELECT f.*,
                   (SELECT COUNT(*) FROM notebooks n WHERE n.folder_id = f.id) AS notebook_count
            FROM notebook_folders f
            ORDER BY f.sort_order ASC, f.updated_at DESC
            """
        ).fetchall()
        out: list[dict[str, Any]] = []
        for r in rows:
            d = dict(r)
            out.append(
                {
                    "id": str(d["id"]),
                    "name": str(d["name"]),
                    "subject_area": str(d.get("subject_area") or "interdisciplinary"),
                    "cover_color": str(d.get("cover_color") or "#3B82C4"),
                    "include_in_flashcards": bool(d.get("include_in_flashcards", 1)),
                    "sort_order": int(d.get("sort_order") or 0),
                    "notebook_count": int(d.get("notebook_count") or 0),
                    "created_at": str(d.get("created_at") or ""),
                    "updated_at": str(d.get("updated_at") or ""),
                }
            )
        return out

    def get_folder(self, folder_id: str) -> dict[str, Any] | None:
        row = self._conn.execute(
            """
            SELECT f.*,
                   (SELECT COUNT(*) FROM notebooks n WHERE n.folder_id = f.id) AS notebook_count
            FROM notebook_folders f
            WHERE f.id = ?
            """,
            (folder_id,),
        ).fetchone()
        if row is None:
            return None
        d = dict(row)
        return {
            "id": str(d["id"]),
            "name": str(d["name"]),
            "subject_area": str(d.get("subject_area") or "interdisciplinary"),
            "cover_color": str(d.get("cover_color") or "#3B82C4"),
            "include_in_flashcards": bool(d.get("include_in_flashcards", 1)),
            "sort_order": int(d.get("sort_order") or 0),
            "notebook_count": int(d.get("notebook_count") or 0),
            "created_at": str(d.get("created_at") or ""),
            "updated_at": str(d.get("updated_at") or ""),
        }

    def create_folder(
        self,
        name: str,
        subject_area: str = "interdisciplinary",
        cover_color: str = "#3B82C4",
        include_in_flashcards: bool = True,
        sort_order: int = 0,
        folder_id: str | None = None,
    ) -> dict[str, Any]:
        fid = folder_id or str(uuid.uuid4())
        existing = self.get_folder(fid)
        if existing is not None:
            return existing
        now = _utc_now()
        with self._conn:
            self._conn.execute(
                """
                INSERT INTO notebook_folders (
                    id, name, subject_area, cover_color, include_in_flashcards,
                    sort_order, created_at, updated_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    fid,
                    name.strip(),
                    subject_area,
                    cover_color,
                    1 if include_in_flashcards else 0,
                    sort_order,
                    now,
                    now,
                ),
            )
        created = self.get_folder(fid)
        assert created is not None
        return created

    def update_folder(
        self,
        folder_id: str,
        *,
        name: str | None = None,
        subject_area: str | None = None,
        cover_color: str | None = None,
        include_in_flashcards: bool | None = None,
        sort_order: int | None = None,
    ) -> dict[str, Any] | None:
        cur = self.get_folder(folder_id)
        if cur is None:
            return None
        now = _utc_now()
        next_name = name.strip() if name is not None else cur["name"]
        next_subj = subject_area if subject_area is not None else cur["subject_area"]
        next_color = cover_color if cover_color is not None else cur["cover_color"]
        next_inc = (
            include_in_flashcards
            if include_in_flashcards is not None
            else bool(cur["include_in_flashcards"])
        )
        next_order = sort_order if sort_order is not None else int(cur["sort_order"])
        with self._conn:
            self._conn.execute(
                """
                UPDATE notebook_folders
                SET name = ?, subject_area = ?, cover_color = ?, include_in_flashcards = ?,
                    sort_order = ?, updated_at = ?
                WHERE id = ?
                """,
                (
                    next_name,
                    next_subj,
                    next_color,
                    1 if next_inc else 0,
                    next_order,
                    now,
                    folder_id,
                ),
            )
            if name is not None:
                self._conn.execute(
                    "UPDATE notebooks SET folder_name = ?, updated_at = ? WHERE folder_id = ?",
                    (next_name, now, folder_id),
                )
        return self.get_folder(folder_id)

    def delete_folder(self, folder_id: str) -> bool:
        now = _utc_now()
        with self._conn:
            self._conn.execute(
                "UPDATE notebooks SET folder_id = NULL, folder_name = '', updated_at = ? WHERE folder_id = ?",
                (now, folder_id),
            )
            cur = self._conn.execute("DELETE FROM notebook_folders WHERE id = ?", (folder_id,))
        return cur.rowcount > 0

    def update_studio_notebook(
        self,
        notebook_id: str,
        *,
        title: str | None = None,
        subject_area: str | None = None,
        folder_id: str | None = None,
        clear_folder: bool = False,
        folder_name: str | None = None,
        cover_color: str | None = None,
        cover_style: str | None = None,
        include_in_flashcards: bool | None = None,
        structured_doc_markdown: str | None = None,
    ) -> dict[str, Any] | None:
        cur = self.get_studio_notebook(notebook_id)
        if cur is None:
            return None
        now = _utc_now()
        next_folder_id = None if clear_folder else (folder_id if folder_id is not None else cur.get("folder_id"))
        next_folder_name = "" if clear_folder else (folder_name if folder_name is not None else cur.get("folder_name", ""))
        if next_folder_id and not next_folder_name:
            f = self.get_folder(str(next_folder_id))
            if f is not None:
                next_folder_name = str(f["name"])
        with self._conn:
            self._conn.execute(
                """
                UPDATE notebooks
                SET title = ?, subject_area = ?, folder_id = ?, folder_name = ?,
                    cover_color = ?, cover_style = ?, include_in_flashcards = ?,
                    structured_doc_markdown = ?, updated_at = ?
                WHERE id = ?
                """,
                (
                    title.strip() if title is not None else cur["title"],
                    subject_area if subject_area is not None else cur["subject_area"],
                    next_folder_id,
                    next_folder_name,
                    cover_color if cover_color is not None else cur["cover_color"],
                    cover_style if cover_style is not None else cur["cover_style"],
                    1 if (include_in_flashcards if include_in_flashcards is not None else cur["include_in_flashcards"]) else 0,
                    structured_doc_markdown if structured_doc_markdown is not None else cur.get("structured_doc_markdown", ""),
                    now,
                    notebook_id,
                ),
            )
        return self.get_studio_notebook(notebook_id)

    def set_page_structured_doc(self, page_id: str, markdown: str) -> None:
        now = _utc_now()
        with self._conn:
            self._conn.execute(
                "UPDATE note_pages SET structured_doc_markdown = ?, updated_at = ? WHERE id = ?",
                (markdown, now, page_id),
            )

    def delete_cards(self, card_ids: list[str]) -> list[str]:
        deleted: list[str] = []
        with self._conn:
            for cid in card_ids:
                cur = self._conn.execute("DELETE FROM cards WHERE id = ?", (cid,))
                if cur.rowcount > 0:
                    deleted.append(cid)
        return deleted

    def list_notebooks_for_flashcard_generation(
        self,
        *,
        folder_ids: list[str] | None = None,
        notebook_ids: list[str] | None = None,
    ) -> list[dict[str, Any]]:
        all_nbs = self.list_studio_notebooks()
        folders_by_id = {f["id"]: f for f in self.list_folders()}
        selected: list[dict[str, Any]] = []
        folder_set = set(folder_ids or [])
        nb_set = set(notebook_ids or [])
        for nb in all_nbs:
            if nb_set:
                if nb["id"] in nb_set:
                    selected.append(nb)
                continue
            if folder_set:
                if nb.get("folder_id") in folder_set:
                    selected.append(nb)
                continue
            fid = nb.get("folder_id")
            if fid and fid in folders_by_id:
                if folders_by_id[fid]["include_in_flashcards"] and nb.get("include_in_flashcards", True):
                    selected.append(nb)
            elif nb.get("include_in_flashcards", True):
                selected.append(nb)
        return selected

    def delete_studio_notebook(self, notebook_id: str) -> bool:
        with self._conn:
            cur = self._conn.execute("DELETE FROM notebooks WHERE id = ?", (notebook_id,))
        return cur.rowcount > 0

    def upsert_studio_page(
        self,
        notebook_id: str,
        page_index: int,
        page_id: str | None = None,
        orientation: str = "portrait",
        template: str = "dot_grid",
        is_bookmarked: bool = False,
        pdf_asset_path: str | None = None,
        pdf_page_index: int | None = None,
        strokes: list[dict[str, Any]] | None = None,
        ocr_markdown: str = "",
        audio_asset_path: str | None = None,
        audio_duration_ms: int = 0,
    ) -> str:
        pid = page_id or str(uuid.uuid4())
        now = _utc_now()
        page_w = LETTER_LANDSCAPE_WIDTH if orientation == "landscape" else LETTER_PORTRAIT_WIDTH
        page_h = LETTER_LANDSCAPE_HEIGHT if orientation == "landscape" else LETTER_PORTRAIT_HEIGHT
        strokes_list = strokes if strokes is not None else []
        strokes_str = json.dumps(strokes_list, ensure_ascii=False)
        content_hash = f"studio_{len(strokes_list)}_{abs(hash(strokes_str)) % 10_000_000}"

        existing = self._conn.execute(
            "SELECT id FROM note_pages WHERE id = ?",
            (pid,),
        ).fetchone()
        with self._conn:
            if existing:
                self._conn.execute(
                    """
                    UPDATE note_pages
                    SET page_index = ?, orientation = ?, template = ?, is_bookmarked = ?,
                        pdf_asset_path = ?, pdf_page_index = ?, page_width = ?, page_height = ?,
                        strokes_json = ?, stroke_count = ?, ocr_markdown = ?,
                        audio_asset_path = ?, audio_duration_ms = ?, content_hash = ?, updated_at = ?
                    WHERE id = ?
                    """,
                    (
                        page_index,
                        orientation,
                        template,
                        1 if is_bookmarked else 0,
                        pdf_asset_path,
                        pdf_page_index,
                        page_w,
                        page_h,
                        strokes_str,
                        len(strokes_list),
                        ocr_markdown,
                        audio_asset_path,
                        audio_duration_ms,
                        content_hash,
                        now,
                        pid,
                    ),
                )
            else:
                self._conn.execute(
                    """
                    INSERT INTO note_pages (
                        id, notebook_id, page_index, external_page_id, content_hash,
                        stroke_count, ocr_markdown, processed_at,
                        orientation, template, is_bookmarked, pdf_asset_path, pdf_page_index,
                        page_width, page_height, strokes_json, audio_asset_path, audio_duration_ms, updated_at
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    (
                        pid,
                        notebook_id,
                        page_index,
                        pid,
                        content_hash,
                        len(strokes_list),
                        ocr_markdown,
                        now,
                        orientation,
                        template,
                        1 if is_bookmarked else 0,
                        pdf_asset_path,
                        pdf_page_index,
                        page_w,
                        page_h,
                        strokes_str,
                        audio_asset_path,
                        audio_duration_ms,
                        now,
                    ),
                )
            self._conn.execute(
                """
                UPDATE notebooks
                SET page_count = (SELECT COUNT(*) FROM note_pages WHERE notebook_id = ?),
                    updated_at = ?
                WHERE id = ?
                """,
                (notebook_id, now, notebook_id),
            )
        return pid

    def apply_notebook_ops(
        self,
        notebook_id: str,
        ops: list[dict[str, Any]],
    ) -> dict[str, int]:
        """Idempotently apply append-only delta operations to a Studio notebook."""
        nb_exists = self._conn.execute(
            "SELECT id FROM notebooks WHERE id = ?", (notebook_id,)
        ).fetchone()
        if nb_exists is None:
            raise LookupError(f"Notebook '{notebook_id}' not found")

        applied = 0
        skipped = 0
        now = _utc_now()

        with self._conn:
            for op in ops:
                client_op_id = str(op["client_op_id"])
                dup = self._conn.execute(
                    "SELECT op_seq FROM notebook_ops WHERE client_op_id = ?",
                    (client_op_id,),
                ).fetchone()
                if dup is not None:
                    skipped += 1
                    continue

                op_type = str(op["op_type"])
                page_id = op.get("page_id")
                payload = dict(op.get("payload") or {})
                created_at = str(op.get("created_at") or now)

                self._apply_single_op_in_tx(notebook_id, page_id, op_type, payload, now)
                self._conn.execute(
                    """
                    INSERT INTO notebook_ops (client_op_id, notebook_id, page_id, op_type, payload_json, created_at)
                    VALUES (?, ?, ?, ?, ?, ?)
                    """,
                    (
                        client_op_id,
                        notebook_id,
                        page_id,
                        op_type,
                        json.dumps(payload, ensure_ascii=False),
                        created_at,
                    ),
                )
                applied += 1

            self._conn.execute(
                """
                UPDATE notebooks
                SET page_count = (SELECT COUNT(*) FROM note_pages WHERE notebook_id = ?),
                    updated_at = ?,
                    last_synced_at = ?
                WHERE id = ?
                """,
                (notebook_id, now, now, notebook_id),
            )

        seq_row = self._conn.execute(
            "SELECT COALESCE(MAX(op_seq), 0) AS seq FROM notebook_ops WHERE notebook_id = ?",
            (notebook_id,),
        ).fetchone()
        return {
            "applied_count": applied,
            "skipped_duplicates": skipped,
            "latest_op_seq": int(seq_row["seq"]) if seq_row else 0,
        }

    def _load_page_strokes_in_tx(self, page_id: str) -> list[dict[str, Any]]:
        row = self._conn.execute(
            "SELECT strokes_json FROM note_pages WHERE id = ?",
            (page_id,),
        ).fetchone()
        if row is None:
            return []
        try:
            loaded = json.loads(str(row["strokes_json"] or "[]"))
            return loaded if isinstance(loaded, list) else []
        except Exception:
            return []

    def _save_page_strokes_in_tx(
        self,
        page_id: str,
        strokes: list[dict[str, Any]],
        now: str,
    ) -> None:
        encoded = json.dumps(strokes, ensure_ascii=False)
        self._conn.execute(
            """
            UPDATE note_pages
            SET strokes_json = ?, stroke_count = ?, updated_at = ?
            WHERE id = ?
            """,
            (encoded, len(strokes), now, page_id),
        )

    def _apply_single_op_in_tx(
        self,
        notebook_id: str,
        page_id: str | None,
        op_type: str,
        payload: dict[str, Any],
        now: str,
    ) -> None:
        if op_type == "add_stroke" and page_id:
            stroke = payload.get("stroke")
            if isinstance(stroke, dict):
                strokes = self._load_page_strokes_in_tx(page_id)
                sid = str(stroke.get("id") or "")
                strokes = [s for s in strokes if str(s.get("id")) != sid]
                strokes.append(stroke)
                self._save_page_strokes_in_tx(page_id, strokes, now)

        elif op_type == "delete_stroke" and page_id:
            ids = set(str(x) for x in payload.get("stroke_ids", []))
            single_id = payload.get("stroke_id")
            if single_id:
                ids.add(str(single_id))
            if ids:
                strokes = [
                    s for s in self._load_page_strokes_in_tx(page_id) if str(s.get("id")) not in ids
                ]
                self._save_page_strokes_in_tx(page_id, strokes, now)

        elif op_type == "update_stroke" and page_id:
            updated_list = payload.get("strokes")
            single = payload.get("stroke")
            to_update: list[dict[str, Any]] = []
            if isinstance(updated_list, list):
                to_update.extend(s for s in updated_list if isinstance(s, dict))
            if isinstance(single, dict):
                to_update.append(single)
            if to_update:
                by_id = {str(s.get("id")): s for s in to_update}
                strokes = self._load_page_strokes_in_tx(page_id)
                new_strokes = [by_id.get(str(s.get("id")), s) for s in strokes]
                existing_ids = {str(s.get("id")) for s in new_strokes}
                for sid, s in by_id.items():
                    if sid not in existing_ids:
                        new_strokes.append(s)
                self._save_page_strokes_in_tx(page_id, new_strokes, now)

        elif op_type == "replace_strokes" and page_id:
            remove_ids = set(str(x) for x in payload.get("remove_ids", []))
            add_strokes = [s for s in payload.get("add_strokes", []) if isinstance(s, dict)]
            if "strokes" in payload and isinstance(payload["strokes"], list):
                strokes = [s for s in payload["strokes"] if isinstance(s, dict)]
            else:
                strokes = [
                    s
                    for s in self._load_page_strokes_in_tx(page_id)
                    if str(s.get("id")) not in remove_ids
                ]
                strokes.extend(add_strokes)
            self._save_page_strokes_in_tx(page_id, strokes, now)

        elif op_type == "upsert_object" and page_id:
            obj = payload.get("object")
            if isinstance(obj, dict):
                oid = str(obj["id"])
                self._conn.execute(
                    """
                    INSERT INTO notebook_objects (
                        id, notebook_id, page_id, object_type, x, y, width, height,
                        rotation, z_index, data_json, updated_at
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    ON CONFLICT(id) DO UPDATE SET
                        page_id = excluded.page_id,
                        object_type = excluded.object_type,
                        x = excluded.x,
                        y = excluded.y,
                        width = excluded.width,
                        height = excluded.height,
                        rotation = excluded.rotation,
                        z_index = excluded.z_index,
                        data_json = excluded.data_json,
                        updated_at = excluded.updated_at
                    """,
                    (
                        oid,
                        notebook_id,
                        page_id,
                        str(obj.get("object_type", "text")),
                        float(obj.get("x", 0.0)),
                        float(obj.get("y", 0.0)),
                        float(obj.get("width", 180.0)),
                        float(obj.get("height", 60.0)),
                        float(obj.get("rotation", 0.0)),
                        int(obj.get("z_index", 0)),
                        json.dumps(obj.get("data", {}), ensure_ascii=False),
                        now,
                    ),
                )

        elif op_type == "delete_object":
            del_oid = payload.get("object_id")
            if del_oid:
                self._conn.execute("DELETE FROM notebook_objects WHERE id = ?", (str(del_oid),))

        elif op_type == "page_meta" and page_id:
            row = self._conn.execute(
                "SELECT orientation, template, is_bookmarked, ocr_markdown, structured_doc_markdown FROM note_pages WHERE id = ?",
                (page_id,),
            ).fetchone()
            if row is not None:
                orientation = str(payload.get("orientation", row["orientation"]))
                template = str(payload.get("template", row["template"]))
                is_bm = 1 if bool(payload.get("is_bookmarked", bool(row["is_bookmarked"]))) else 0
                ocr = str(payload.get("ocr_markdown", row["ocr_markdown"] or ""))
                sdoc = str(payload.get("structured_doc_markdown", row["structured_doc_markdown"] or ""))
                w = LETTER_LANDSCAPE_WIDTH if orientation == "landscape" else LETTER_PORTRAIT_WIDTH
                h = LETTER_LANDSCAPE_HEIGHT if orientation == "landscape" else LETTER_PORTRAIT_HEIGHT
                self._conn.execute(
                    """
                    UPDATE note_pages
                    SET orientation = ?, template = ?, is_bookmarked = ?,
                        page_width = ?, page_height = ?, ocr_markdown = ?,
                        structured_doc_markdown = ?, updated_at = ?
                    WHERE id = ?
                    """,
                    (orientation, template, is_bm, w, h, ocr, sdoc, now, page_id),
                )

        elif op_type == "page_insert":
            new_pid = str(payload.get("page_id") or page_id or uuid.uuid4())
            insert_idx = int(payload.get("page_index", 0))
            orientation = str(payload.get("orientation", "portrait"))
            template = str(payload.get("template", "dot_grid"))
            w = LETTER_LANDSCAPE_WIDTH if orientation == "landscape" else LETTER_PORTRAIT_WIDTH
            h = LETTER_LANDSCAPE_HEIGHT if orientation == "landscape" else LETTER_PORTRAIT_HEIGHT
            strokes_str = json.dumps(payload.get("strokes", []), ensure_ascii=False)
            self._conn.execute(
                "UPDATE note_pages SET page_index = page_index + 1 WHERE notebook_id = ? AND page_index >= ?",
                (notebook_id, insert_idx),
            )
            self._conn.execute(
                """
                INSERT INTO note_pages (
                    id, notebook_id, page_index, external_page_id, content_hash,
                    stroke_count, ocr_markdown, processed_at,
                    orientation, template, is_bookmarked, pdf_asset_path, pdf_page_index,
                    page_width, page_height, strokes_json, updated_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT(id) DO UPDATE SET
                    page_index = excluded.page_index,
                    stroke_count = excluded.stroke_count,
                    ocr_markdown = excluded.ocr_markdown,
                    orientation = excluded.orientation,
                    template = excluded.template,
                    is_bookmarked = excluded.is_bookmarked,
                    pdf_asset_path = excluded.pdf_asset_path,
                    pdf_page_index = excluded.pdf_page_index,
                    page_width = excluded.page_width,
                    page_height = excluded.page_height,
                    strokes_json = excluded.strokes_json,
                    updated_at = excluded.updated_at
                """,
                (
                    new_pid,
                    notebook_id,
                    insert_idx,
                    new_pid,
                    f"ins_{new_pid}",
                    len(payload.get("strokes", [])),
                    str(payload.get("ocr_markdown", "")),
                    now,
                    orientation,
                    template,
                    1 if payload.get("is_bookmarked") else 0,
                    payload.get("pdf_asset_path"),
                    payload.get("pdf_page_index"),
                    w,
                    h,
                    strokes_str,
                    now,
                ),
            )
            for ob in payload.get("objects", []):
                if not isinstance(ob, dict):
                    continue
                oid = str(ob.get("id") or uuid.uuid4())
                self._conn.execute(
                    """
                    INSERT INTO notebook_objects (
                        id, notebook_id, page_id, object_type, x, y, width, height,
                        rotation, z_index, data_json, updated_at
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    ON CONFLICT(id) DO UPDATE SET
                        page_id = excluded.page_id,
                        object_type = excluded.object_type,
                        x = excluded.x,
                        y = excluded.y,
                        width = excluded.width,
                        height = excluded.height,
                        rotation = excluded.rotation,
                        z_index = excluded.z_index,
                        data_json = excluded.data_json,
                        updated_at = excluded.updated_at
                    """,
                    (
                        oid,
                        notebook_id,
                        new_pid,
                        str(ob.get("object_type", "text")),
                        float(ob.get("x", 0.0)),
                        float(ob.get("y", 0.0)),
                        float(ob.get("width", 180.0)),
                        float(ob.get("height", 60.0)),
                        float(ob.get("rotation", 0.0)),
                        int(ob.get("z_index", 0)),
                        json.dumps(ob.get("data", {}), ensure_ascii=False),
                        now,
                    ),
                )

        elif op_type == "page_delete":
            target_pid = str(payload.get("page_id") or page_id or "")
            if target_pid:
                self._conn.execute(
                    "DELETE FROM note_pages WHERE id = ? AND notebook_id = ?",
                    (target_pid, notebook_id),
                )
                rem = self._conn.execute(
                    "SELECT id FROM note_pages WHERE notebook_id = ? ORDER BY page_index ASC",
                    (notebook_id,),
                ).fetchall()
                for new_idx, r in enumerate(rem):
                    self._conn.execute(
                        "UPDATE note_pages SET page_index = ? WHERE id = ?",
                        (new_idx, str(r["id"])),
                    )

        elif op_type == "page_reorder":
            ordered_ids = [str(x) for x in payload.get("page_ids", [])]
            for new_idx, pid in enumerate(ordered_ids):
                self._conn.execute(
                    "UPDATE note_pages SET page_index = ?, updated_at = ? WHERE id = ? AND notebook_id = ?",
                    (new_idx, now, pid, notebook_id),
                )

        elif op_type == "audio_attach" and page_id:
            self._conn.execute(
                """
                UPDATE note_pages
                SET audio_asset_path = ?, audio_duration_ms = ?, updated_at = ?
                WHERE id = ?
                """,
                (
                    payload.get("audio_asset_path"),
                    int(payload.get("audio_duration_ms", 0)),
                    now,
                    page_id,
                ),
            )

    def pull_notebook_ops(self, notebook_id: str, since_seq: int = 0) -> list[dict[str, Any]]:
        rows = self._conn.execute(
            """
            SELECT op_seq, client_op_id, notebook_id, page_id, op_type, payload_json, created_at
            FROM notebook_ops
            WHERE notebook_id = ? AND op_seq > ?
            ORDER BY op_seq ASC
            """,
            (notebook_id, since_seq),
        ).fetchall()
        return [
            {
                "op_seq": int(r["op_seq"]),
                "client_op_id": str(r["client_op_id"]),
                "notebook_id": str(r["notebook_id"]),
                "page_id": r["page_id"],
                "op_type": str(r["op_type"]),
                "payload": json.loads(str(r["payload_json"])),
                "created_at": str(r["created_at"]),
            }
            for r in rows
        ]

    def list_notebook_anchors(self, notebook_id: str) -> list[dict[str, Any]]:
        """Return FSRS mastery anchors on each page of a notebook, including live retrievability R."""
        rows = self._conn.execute(
            """
            SELECT c.id AS card_id, c.concept_id, c.title, c.archetype,
                   COALESCE(c.anchor_page_id, co.page_id) AS page_id,
                   COALESCE(c.anchor_bbox_json, co.anchor_bbox_json) AS bbox_json,
                   COALESCE(np.page_index, 0) AS page_index,
                   f.stability, f.difficulty, f.reps, f.due, f.last_review,
                   EXISTS(
                       SELECT 1 FROM review_logs rl
                       WHERE rl.card_id = c.id AND rl.hypercorrection_triggered = 1
                   ) AS has_hc
            FROM cards c
            JOIN concepts co ON co.id = c.concept_id
            JOIN fsrs_states f ON f.card_id = c.id
            LEFT JOIN note_pages np ON np.id = COALESCE(c.anchor_page_id, co.page_id)
            WHERE co.notebook_id = ?
            ORDER BY page_index ASC, c.created_at ASC
            """,
            (notebook_id,),
        ).fetchall()

        now = datetime.now(UTC)
        anchors: list[dict[str, Any]] = []
        for r in rows:
            d = dict(r)
            stab = float(d["stability"]) if d.get("stability") is not None else None
            retrievability = 0.0
            if stab and stab > 0:
                last_rev_str = d.get("last_review")
                elapsed_days = 0.0
                if last_rev_str:
                    try:
                        lr = datetime.fromisoformat(str(last_rev_str).replace("Z", "+00:00"))
                        elapsed_days = max(0.0, (now - lr).total_seconds() / 86400.0)
                    except Exception:
                        elapsed_days = 0.0
                # FSRS-5 power forgetting curve approximation
                retrievability = round(math.pow(1.0 + elapsed_days / (9.0 * stab), -1.0), 4)
            elif int(d.get("reps") or 0) > 0:
                retrievability = 0.75

            raw_bbox = d.get("bbox_json")
            bbox: dict[str, float] | None = None
            if isinstance(raw_bbox, str) and raw_bbox.strip():
                try:
                    parsed = json.loads(raw_bbox)
                    if isinstance(parsed, dict) and {"x", "y", "width", "height"}.issubset(parsed):
                        bbox = {
                            "x": float(parsed["x"]),
                            "y": float(parsed["y"]),
                            "width": float(parsed["width"]),
                            "height": float(parsed["height"]),
                        }
                except Exception:
                    bbox = None

            anchors.append(
                {
                    "card_id": str(d["card_id"]),
                    "concept_id": str(d["concept_id"]),
                    "notebook_id": notebook_id,
                    "page_id": str(d.get("page_id") or ""),
                    "page_index": int(d.get("page_index") or 0),
                    "title": str(d["title"]),
                    "archetype": str(d["archetype"]),
                    "anchor_bbox": bbox,
                    "stability": stab,
                    "difficulty": float(d["difficulty"]) if d.get("difficulty") is not None else None,
                    "retrievability": retrievability,
                    "reps": int(d.get("reps") or 0),
                    "has_hypercorrection": bool(d.get("has_hc")),
                    "due": str(d.get("due") or ""),
                }
            )
        return anchors

    def update_page_ocr_and_embedding(
        self,
        page_id: str,
        ocr_markdown: str,
        embedding: list[float] | None = None,
        clear_embedding: bool = False,
    ) -> None:
        now = _utc_now()
        with self._conn:
            if embedding is not None:
                self._conn.execute(
                    "UPDATE note_pages SET ocr_markdown = ?, embedding_json = ?, updated_at = ? WHERE id = ?",
                    (ocr_markdown, json.dumps(embedding), now, page_id),
                )
            elif clear_embedding:
                self._conn.execute(
                    "UPDATE note_pages SET ocr_markdown = ?, embedding_json = NULL, updated_at = ? WHERE id = ?",
                    (ocr_markdown, now, page_id),
                )
            else:
                self._conn.execute(
                    "UPDATE note_pages SET ocr_markdown = ?, updated_at = ? WHERE id = ?",
                    (ocr_markdown, now, page_id),
                )

    def list_searchable_pages(self) -> list[dict[str, Any]]:
        rows = self._conn.execute(
            """
            SELECT p.id AS page_id, p.notebook_id, p.page_index, p.ocr_markdown, p.embedding_json,
                   n.title AS notebook_title, n.subject_area
            FROM note_pages p
            JOIN notebooks n ON n.id = p.notebook_id
            """
        ).fetchall()
        out: list[dict[str, Any]] = []
        for r in rows:
            d = dict(r)
            # Also collect LaTeX/text object content for zero-latency search
            objs = self._conn.execute(
                "SELECT data_json FROM notebook_objects WHERE page_id = ? AND object_type IN ('text', 'latex', 'socratic_note')",
                (str(d["page_id"]),),
            ).fetchall()
            extra_texts: list[str] = []
            for o in objs:
                try:
                    od = json.loads(str(o["data_json"]))
                    for k in ("text", "latex", "marginal_note", "socratic_question"):
                        if od.get(k):
                            extra_texts.append(str(od[k]))
                except Exception:
                    continue
            d["combined_text"] = "\n".join(
                t for t in [str(d.get("ocr_markdown") or ""), *extra_texts] if t.strip()
            )
            out.append(d)
        return out

    def list_concepts_for_notebook(self, notebook_id: str | None = None) -> list[dict[str, Any]]:
        if notebook_id:
            rows = self._conn.execute(
                """
                SELECT co.*, n.title AS notebook_title, np.page_index AS page_index
                FROM concepts co
                JOIN notebooks n ON n.id = co.notebook_id
                LEFT JOIN note_pages np ON np.id = co.page_id
                WHERE co.notebook_id = ?
                ORDER BY co.created_at ASC
                """,
                (notebook_id,),
            ).fetchall()
        else:
            rows = self._conn.execute(
                """
                SELECT co.*, n.title AS notebook_title, np.page_index AS page_index
                FROM concepts co
                JOIN notebooks n ON n.id = co.notebook_id
                LEFT JOIN note_pages np ON np.id = co.page_id
                ORDER BY co.created_at ASC
                """
            ).fetchall()
        return [dict(r) for r in rows]

    def restore_notebook_document(
        self,
        doc: dict[str, Any],
        page_index_only: int | None = None,
    ) -> None:
        """Apply a deserialized notebook.knote.json snapshot back into SQLite safely."""
        nb_id = str(doc["id"])
        now = _utc_now()
        pages_in = list(doc.get("pages") or [])

        with self._conn:
            existing_nb = self._conn.execute(
                "SELECT id FROM notebooks WHERE id = ?", (nb_id,)
            ).fetchone()
            if existing_nb is None:
                self._conn.execute(
                    """
                    INSERT INTO notebooks (
                        id, source_type, source_path, title, subject_area, language,
                        folder_name, cover_color, default_template, page_count, last_synced_at, updated_at
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    (
                        nb_id,
                        str(doc.get("source_type", "kandly_native")),
                        str(doc.get("source_path") or f"kandly://{nb_id}"),
                        str(doc.get("title", "Restored Notebook")),
                        str(doc.get("subject_area", "mathematics")),
                        str(doc.get("language", "es")),
                        str(doc.get("folder_name", "")),
                        str(doc.get("cover_color", "#E65C00")),
                        str(doc.get("default_template", "dot_grid")),
                        len(pages_in),
                        now,
                        now,
                    ),
                )

            if page_index_only is not None:
                target_pages = [p for p in pages_in if int(p.get("page_index", -1)) == page_index_only]
                target_pids = {str(p["id"]) for p in target_pages}
                # Remove any different page currently occupying page_index_only to avoid duplicate page_index
                cur_at_idx = self._conn.execute(
                    "SELECT id FROM note_pages WHERE notebook_id = ? AND page_index = ?",
                    (nb_id, page_index_only),
                ).fetchall()
                for row in cur_at_idx:
                    if str(row["id"]) not in target_pids:
                        self._conn.execute("DELETE FROM note_pages WHERE id = ?", (str(row["id"]),))
            else:
                target_pages = pages_in
                target_pids = {str(p["id"]) for p in target_pages}
                # Preserve existing page rows whose IDs remain so FK concepts.page_id is NEVER wiped!
                existing_pids = [
                    str(r["id"])
                    for r in self._conn.execute(
                        "SELECT id FROM note_pages WHERE notebook_id = ?", (nb_id,)
                    ).fetchall()
                ]
                for epid in existing_pids:
                    if epid not in target_pids:
                        self._conn.execute("DELETE FROM note_pages WHERE id = ?", (epid,))

            for p in target_pages:
                pid = str(p["id"])
                pidx = int(p.get("page_index", 0))
                strokes = p.get("strokes", [])
                self._conn.execute(
                    """
                    INSERT INTO note_pages (
                        id, notebook_id, page_index, external_page_id, content_hash,
                        stroke_count, ocr_markdown, processed_at,
                        orientation, template, is_bookmarked, pdf_asset_path, pdf_page_index,
                        page_width, page_height, strokes_json, audio_asset_path, audio_duration_ms, updated_at
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    ON CONFLICT(id) DO UPDATE SET
                        page_index = excluded.page_index,
                        content_hash = excluded.content_hash,
                        stroke_count = excluded.stroke_count,
                        ocr_markdown = excluded.ocr_markdown,
                        orientation = excluded.orientation,
                        template = excluded.template,
                        is_bookmarked = excluded.is_bookmarked,
                        pdf_asset_path = excluded.pdf_asset_path,
                        pdf_page_index = excluded.pdf_page_index,
                        page_width = excluded.page_width,
                        page_height = excluded.page_height,
                        strokes_json = excluded.strokes_json,
                        audio_asset_path = excluded.audio_asset_path,
                        audio_duration_ms = excluded.audio_duration_ms,
                        updated_at = excluded.updated_at
                    """,
                    (
                        pid,
                        nb_id,
                        pidx,
                        pid,
                        f"restored_{pid}",
                        len(strokes),
                        str(p.get("ocr_markdown", "")),
                        now,
                        str(p.get("orientation", "portrait")),
                        str(p.get("template", "dot_grid")),
                        1 if p.get("is_bookmarked") else 0,
                        p.get("pdf_asset_path"),
                        p.get("pdf_page_index"),
                        float(p.get("page_width", LETTER_PORTRAIT_WIDTH)),
                        float(p.get("page_height", LETTER_PORTRAIT_HEIGHT)),
                        json.dumps(strokes, ensure_ascii=False),
                        p.get("audio_asset_path"),
                        int(p.get("audio_duration_ms", 0)),
                        now,
                    ),
                )
                self._conn.execute("DELETE FROM notebook_objects WHERE page_id = ?", (pid,))
                for ob in p.get("objects", []):
                    self._conn.execute(
                        """
                        INSERT OR REPLACE INTO notebook_objects (
                            id, notebook_id, page_id, object_type, x, y, width, height,
                            rotation, z_index, data_json, updated_at
                        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                        """,
                        (
                            str(ob["id"]),
                            nb_id,
                            pid,
                            str(ob.get("object_type", "text")),
                            float(ob.get("x", 0.0)),
                            float(ob.get("y", 0.0)),
                            float(ob.get("width", 180.0)),
                            float(ob.get("height", 60.0)),
                            float(ob.get("rotation", 0.0)),
                            int(ob.get("z_index", 0)),
                            json.dumps(ob.get("data", {}), ensure_ascii=False),
                            now,
                        ),
                    )
            self._conn.execute(
                """
                UPDATE notebooks
                SET page_count = (SELECT COUNT(*) FROM note_pages WHERE notebook_id = ?),
                    updated_at = ?
                WHERE id = ?
                """,
                (nb_id, now, nb_id),
            )

    def close(self) -> None:
        self._conn.close()


LocalVault = VaultRepository
