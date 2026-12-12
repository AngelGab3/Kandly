"""SQLite state tracking for incremental page-level ingestion."""

from __future__ import annotations

import sqlite3
from datetime import datetime, timezone
from pathlib import Path


class StateDB:
    """Tracks page content hashes so unchanged pages are not reprocessed."""

    def __init__(self, db_path: Path) -> None:
        self.db_path = Path(db_path)
        self.db_path.parent.mkdir(parents=True, exist_ok=True)
        self._conn = sqlite3.connect(str(self.db_path))
        self._init_schema()

    def _init_schema(self) -> None:
        self._conn.execute(
            """
            CREATE TABLE IF NOT EXISTS processed_pages (
                source_path TEXT NOT NULL,
                page_key TEXT NOT NULL,
                content_hash TEXT NOT NULL,
                stroke_count INTEGER NOT NULL DEFAULT 0,
                updated_at TEXT NOT NULL,
                PRIMARY KEY (source_path, page_key)
            )
            """
        )
        self._conn.commit()

    def has_page_changed(self, source_path: str, page_key: str, content_hash: str) -> bool:
        """Return True if the page has never been processed or its hash changed."""
        cur = self._conn.execute(
            "SELECT content_hash FROM processed_pages WHERE source_path = ? AND page_key = ?",
            (source_path, page_key),
        )
        row = cur.fetchone()
        if row is None:
            return True
        return row[0] != content_hash

    def mark_page_processed(
        self,
        source_path: str,
        page_key: str,
        content_hash: str,
        stroke_count: int = 0,
    ) -> None:
        """Record or update the processed hash for a page."""
        now = datetime.now(timezone.utc).isoformat()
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
        self._conn.commit()

    def close(self) -> None:
        self._conn.close()
