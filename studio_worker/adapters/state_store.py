"""SQLite state tracking for incremental ingestion and resumable pipeline checkpoints."""

from __future__ import annotations

import json
import sqlite3
from datetime import UTC, datetime
from pathlib import Path
from typing import Any


class StateStore:
    """Tracks page content hashes and mid-pipeline stage checkpoints."""

    def __init__(self, db_path: Path) -> None:
        self.db_path = Path(db_path)
        self.db_path.parent.mkdir(parents=True, exist_ok=True)
        self._conn = sqlite3.connect(str(self.db_path))
        self._conn.execute("PRAGMA journal_mode = WAL;")
        self._init_schema()

    def _init_schema(self) -> None:
        with self._conn:
            self._conn.executescript(
                """
                CREATE TABLE IF NOT EXISTS processed_pages (
                    source_path TEXT NOT NULL,
                    page_key TEXT NOT NULL,
                    content_hash TEXT NOT NULL,
                    stroke_count INTEGER NOT NULL DEFAULT 0,
                    updated_at TEXT NOT NULL,
                    PRIMARY KEY (source_path, page_key)
                );

                CREATE TABLE IF NOT EXISTS pipeline_checkpoints (
                    source_path TEXT NOT NULL,
                    page_key TEXT NOT NULL,
                    content_hash TEXT NOT NULL,
                    stage TEXT NOT NULL,
                    payload_json TEXT NOT NULL,
                    updated_at TEXT NOT NULL,
                    PRIMARY KEY (source_path, page_key)
                );
                """
            )

    def has_page_changed(self, source_path: str, page_key: str, content_hash: str) -> bool:
        """Return True if the page has never been processed or its hash changed."""
        cur = self._conn.execute(
            "SELECT content_hash FROM processed_pages WHERE source_path = ? AND page_key = ?",
            (source_path, page_key),
        )
        row = cur.fetchone()
        if row is None:
            return True
        return str(row[0]) != content_hash

    def mark_page_processed(
        self,
        source_path: str,
        page_key: str,
        content_hash: str,
        stroke_count: int = 0,
    ) -> None:
        """Record or update the processed hash for a page and clear temporary checkpoint."""
        now = datetime.now(UTC).isoformat()
        with self._conn:
            self._conn.execute(
                """
                INSERT INTO processed_pages (source_path, page_key, content_hash, stroke_count, updated_at)
                VALUES (?, ?, ?, ?, ?)
                ON CONFLICT(source_path, page_key) DO UPDATE SET
                    content_hash = excluded.content_hash,
                    stroke_count = excluded.stroke_count,
                    updated_at = excluded.updated_at
                """,
                (source_path, page_key, content_hash, stroke_count, now),
            )
            self._conn.execute(
                "DELETE FROM pipeline_checkpoints WHERE source_path = ? AND page_key = ?",
                (source_path, page_key),
            )

    def save_checkpoint(
        self,
        source_path: str,
        page_key: str,
        content_hash: str,
        stage: str,
        payload: dict[str, Any],
    ) -> None:
        """Persist intermediate stage state so interrupted runs resume idempotently."""
        now = datetime.now(UTC).isoformat()
        with self._conn:
            self._conn.execute(
                """
                INSERT INTO pipeline_checkpoints (source_path, page_key, content_hash, stage, payload_json, updated_at)
                VALUES (?, ?, ?, ?, ?, ?)
                ON CONFLICT(source_path, page_key) DO UPDATE SET
                    content_hash = excluded.content_hash,
                    stage = excluded.stage,
                    payload_json = excluded.payload_json,
                    updated_at = excluded.updated_at
                """,
                (source_path, page_key, content_hash, stage, json.dumps(payload, ensure_ascii=False), now),
            )

    def get_checkpoint(
        self,
        source_path: str,
        page_key: str,
        expected_hash: str,
    ) -> dict[str, Any] | None:
        """Return matching stage/payload checkpoint if hash still matches the source page."""
        row = self._conn.execute(
            """
            SELECT content_hash, stage, payload_json
            FROM pipeline_checkpoints
            WHERE source_path = ? AND page_key = ?
            """,
            (source_path, page_key),
        ).fetchone()
        if row is None or str(row[0]) != expected_hash:
            return None
        return {
            "stage": str(row[1]),
            "payload": dict(json.loads(str(row[2]))),
        }

    def clear_checkpoint(self, source_path: str, page_key: str) -> None:
        with self._conn:
            self._conn.execute(
                "DELETE FROM pipeline_checkpoints WHERE source_path = ? AND page_key = ?",
                (source_path, page_key),
            )

    def close(self) -> None:
        self._conn.close()


StateDB = StateStore
