"""Tests for reversible SQLite vault migration (up, backup verification, down roundtrip)."""

from __future__ import annotations

import json
import sqlite3
from pathlib import Path

from studio_worker.scripts.migrate_vault import MIGRATION_VERSION, migrate_down, migrate_up


def _create_legacy_vault(tmp_path: Path) -> tuple[Path, Path]:
    vault_dir = tmp_path / "vault"
    vault_dir.mkdir(parents=True, exist_ok=True)
    db_path = vault_dir / "knowledge.sqlite"
    state_path = vault_dir / ".studio_state.sqlite"

    conn = sqlite3.connect(str(db_path))
    conn.executescript(
        """
        CREATE TABLE cards (
            id TEXT PRIMARY KEY,
            concept_id TEXT NOT NULL,
            status TEXT NOT NULL DEFAULT 'active',
            scheduled_release_date TEXT NOT NULL,
            created_at TEXT NOT NULL
        );
        CREATE TABLE fsrs_states (
            card_id TEXT PRIMARY KEY,
            state_json TEXT NOT NULL,
            due TEXT NOT NULL,
            reps INTEGER NOT NULL DEFAULT 0,
            lapses INTEGER NOT NULL DEFAULT 0
        );
        CREATE TABLE review_logs (
            id TEXT PRIMARY KEY,
            card_id TEXT NOT NULL,
            confidence_level INTEGER NOT NULL,
            rating INTEGER NOT NULL,
            attempt_count INTEGER NOT NULL,
            rubric_evaluation_json TEXT NOT NULL,
            hypercorrection_triggered INTEGER NOT NULL DEFAULT 0,
            hypercorrection_resolved INTEGER NOT NULL DEFAULT 0,
            reviewed_at TEXT NOT NULL
        );
        INSERT INTO cards (id, concept_id, status, scheduled_release_date, created_at)
        VALUES ('card-1', 'c-1', 'active', '2026-12-12', '2026-12-12T00:00:00Z');
        INSERT INTO fsrs_states (card_id, state_json, due, reps, lapses)
        VALUES ('card-1', '{}', '2026-12-12T00:00:00Z', 0, 0),
               ('orphan-1', '{}', '2026-12-12T00:00:00Z', 2, 1);
        """
    )
    conn.close()

    sconn = sqlite3.connect(str(state_path))
    sconn.execute(
        "CREATE TABLE processed_pages (source_path TEXT, page_key TEXT, content_hash TEXT, stroke_count INT, updated_at TEXT)"
    )
    sconn.close()
    return vault_dir, state_path


def test_migrate_vault_dry_run_up_and_down_roundtrip(tmp_path: Path) -> None:
    vault_dir, state_path = _create_legacy_vault(tmp_path)

    dry = migrate_up(vault_dir, state_db_path=state_path, dry_run=True)
    assert dry["orphan_fsrs_count"] == 1
    assert not (vault_dir / "backups").exists()

    up_res = migrate_up(vault_dir, state_db_path=state_path, dry_run=False)
    assert up_res["orphan_fsrs_count"] == 1
    assert up_res["orphan_export_path"] is not None
    orphan_json = json.loads(Path(str(up_res["orphan_export_path"])).read_text(encoding="utf-8"))
    assert len(orphan_json) == 1
    assert orphan_json[0]["card_id"] == "orphan-1"

    conn = sqlite3.connect(str(vault_dir / "knowledge.sqlite"))
    try:
        assert conn.execute("SELECT COUNT(*) FROM fsrs_states").fetchone()[0] == 1
        assert conn.execute("PRAGMA journal_mode").fetchone()[0].lower() == "wal"
        cols = {r[1] for r in conn.execute("PRAGMA table_info(review_logs)").fetchall()}
        assert "pre_review_fsrs_json" in cols
        mig = conn.execute("SELECT version FROM schema_migrations").fetchone()
        assert mig is not None and mig[0] == MIGRATION_VERSION
    finally:
        conn.close()

    sconn = sqlite3.connect(str(state_path))
    try:
        tables = {
            r[0]
            for r in sconn.execute(
                "SELECT name FROM sqlite_master WHERE type='table'"
            ).fetchall()
        }
        assert "pipeline_checkpoints" in tables
    finally:
        sconn.close()

    down_res = migrate_down(vault_dir, state_db_path=state_path, dry_run=False)
    assert len(down_res["restored"]) == 2

    conn2 = sqlite3.connect(str(vault_dir / "knowledge.sqlite"))
    try:
        assert conn2.execute("SELECT COUNT(*) FROM fsrs_states").fetchone()[0] == 2
        cols2 = {r[1] for r in conn2.execute("PRAGMA table_info(review_logs)").fetchall()}
        assert "pre_review_fsrs_json" not in cols2
    finally:
        conn2.close()
