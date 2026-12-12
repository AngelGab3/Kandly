"""SQLite VaultRepository encapsulating all persistence queries without external _conn access."""

from __future__ import annotations

import json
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

            CREATE INDEX IF NOT EXISTS idx_cards_status_release
                ON cards (status, scheduled_release_date, created_at);
            CREATE INDEX IF NOT EXISTS idx_fsrs_due
                ON fsrs_states (due);
            CREATE INDEX IF NOT EXISTS idx_review_logs_hc_pending
                ON review_logs (hypercorrection_triggered, hypercorrection_resolved, reviewed_at);
            """
        )
        cols = {
            str(r["name"])
            for r in self._conn.execute("PRAGMA table_info(review_logs)").fetchall()
        }
        if "hypercorrection_resolved" not in cols:
            self._conn.execute(
                "ALTER TABLE review_logs ADD COLUMN hypercorrection_resolved INTEGER NOT NULL DEFAULT 0"
            )
        if "pre_review_fsrs_json" not in cols:
            self._conn.execute("ALTER TABLE review_logs ADD COLUMN pre_review_fsrs_json TEXT")
        self._conn.commit()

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
    ) -> str:
        cid = str(uuid.uuid4())
        with self._conn:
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
        return cid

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
        with self._conn:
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
                   co.title AS concept_title, n.title AS notebook_title, n.subject_area
            FROM cards c
            JOIN fsrs_states f ON f.card_id = c.id
            JOIN concepts co ON co.id = c.concept_id
            JOIN notebooks n ON n.id = co.notebook_id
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
            out.append(d)
        return out

    def list_due_cards(self, as_of_iso: str | None = None) -> list[dict[str, Any]]:
        cutoff = as_of_iso or _utc_now()
        today = date.today().isoformat()
        rows = self._conn.execute(
            """
            SELECT c.*, f.due, f.stability, f.difficulty, f.reps, f.lapses,
                   co.title AS concept_title, n.title AS notebook_title, n.subject_area
            FROM cards c
            JOIN fsrs_states f ON f.card_id = c.id
            JOIN concepts co ON co.id = c.concept_id
            JOIN notebooks n ON n.id = co.notebook_id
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

    def close(self) -> None:
        self._conn.close()


LocalVault = VaultRepository
