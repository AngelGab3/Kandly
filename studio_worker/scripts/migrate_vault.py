"""Reversible SQLite migration and SHA-256 backup tool for Kandly vault databases."""

from __future__ import annotations

import argparse
import hashlib
import json
import shutil
import sqlite3
from datetime import UTC, datetime
from pathlib import Path
from typing import Any

MIGRATION_VERSION = "0001_wal_indexes_prereview_cleanup"


def compute_sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def create_verified_backup(vault_dir: Path, state_db_path: Path | None = None) -> dict[str, Any]:
    """Copy knowledge.sqlite and .studio_state.sqlite into vault/backups with .sha256 verification."""
    backup_dir = vault_dir / "backups"
    backup_dir.mkdir(parents=True, exist_ok=True)
    ts = datetime.now(UTC).strftime("%Y%m%d_%H%M%S")
    result: dict[str, Any] = {"timestamp": ts, "files": []}

    targets: list[tuple[str, Path]] = [("knowledge", vault_dir / "knowledge.sqlite")]
    resolved_state = state_db_path or (vault_dir / ".studio_state.sqlite")
    if resolved_state.exists():
        targets.append(("state", resolved_state))

    for prefix, src in targets:
        if not src.exists():
            continue
        dst = backup_dir / f"{prefix}_{ts}.sqlite.bak"
        shutil.copy2(src, dst)
        src_hash = compute_sha256(src)
        dst_hash = compute_sha256(dst)
        if src_hash != dst_hash:
            raise RuntimeError(f"Backup checksum mismatch for {src} -> {dst}")
        sha_file = dst.with_suffix(".sqlite.bak.sha256")
        sha_file.write_text(f"{dst_hash}  {dst.name}\n", encoding="utf-8")
        result["files"].append(
            {
                "kind": prefix,
                "source": str(src),
                "backup": str(dst),
                "sha256": dst_hash,
            }
        )
    return result


def migrate_up(
    vault_dir: Path,
    state_db_path: Path | None = None,
    dry_run: bool = False,
) -> dict[str, Any]:
    """Back up databases, enable WAL + indexes + pre_review_fsrs_json, and export/remove orphans."""
    vault_dir = Path(vault_dir)
    knowledge_db = vault_dir / "knowledge.sqlite"
    resolved_state = Path(state_db_path) if state_db_path else (vault_dir / ".studio_state.sqlite")
    if not knowledge_db.exists():
        raise FileNotFoundError(f"Vault database not found at {knowledge_db}")

    summary: dict[str, Any] = {
        "action": "up",
        "dry_run": dry_run,
        "knowledge_db": str(knowledge_db),
        "state_db": str(resolved_state),
        "orphan_fsrs_count": 0,
        "orphan_export_path": None,
        "backup": None,
    }

    conn_ro = sqlite3.connect(str(knowledge_db))
    conn_ro.row_factory = sqlite3.Row
    try:
        orphans = conn_ro.execute(
            "SELECT * FROM fsrs_states WHERE card_id NOT IN (SELECT id FROM cards)"
        ).fetchall()
        orphan_rows = [dict(r) for r in orphans]
        rl_cols = {
            str(r["name"])
            for r in conn_ro.execute("PRAGMA table_info(review_logs)").fetchall()
        }
        journal_mode = conn_ro.execute("PRAGMA journal_mode").fetchone()[0]
    finally:
        conn_ro.close()

    summary["orphan_fsrs_count"] = len(orphan_rows)
    summary["current_journal_mode"] = str(journal_mode)
    summary["has_pre_review_fsrs_json"] = "pre_review_fsrs_json" in rl_cols

    if dry_run:
        return summary

    backup_info = create_verified_backup(vault_dir, resolved_state)
    summary["backup"] = backup_info
    ts = str(backup_info["timestamp"])

    if orphan_rows:
        orphan_file = vault_dir / "backups" / f"orphan_fsrs_{ts}.json"
        orphan_file.write_text(json.dumps(orphan_rows, indent=2) + "\n", encoding="utf-8")
        summary["orphan_export_path"] = str(orphan_file)

    conn = sqlite3.connect(str(knowledge_db))
    try:
        conn.execute("PRAGMA journal_mode = WAL;")
        conn.execute("PRAGMA foreign_keys = ON;")
        with conn:
            conn.executescript(
                """
                CREATE TABLE IF NOT EXISTS schema_migrations (
                    version TEXT PRIMARY KEY,
                    applied_at TEXT NOT NULL
                );
                CREATE INDEX IF NOT EXISTS idx_cards_status_release
                    ON cards (status, scheduled_release_date, created_at);
                CREATE INDEX IF NOT EXISTS idx_fsrs_due
                    ON fsrs_states (due);
                CREATE INDEX IF NOT EXISTS idx_review_logs_hc_pending
                    ON review_logs (hypercorrection_triggered, hypercorrection_resolved, reviewed_at);
                """
            )
            if "pre_review_fsrs_json" not in rl_cols:
                conn.execute("ALTER TABLE review_logs ADD COLUMN pre_review_fsrs_json TEXT")
            if orphan_rows:
                conn.execute(
                    "DELETE FROM fsrs_states WHERE card_id NOT IN (SELECT id FROM cards)"
                )
            conn.execute(
                """
                INSERT OR IGNORE INTO schema_migrations (version, applied_at)
                VALUES (?, ?)
                """,
                (MIGRATION_VERSION, datetime.now(UTC).isoformat()),
            )
    finally:
        conn.close()

    if resolved_state.exists():
        sconn = sqlite3.connect(str(resolved_state))
        try:
            sconn.execute("PRAGMA journal_mode = WAL;")
            with sconn:
                sconn.execute(
                    """
                    CREATE TABLE IF NOT EXISTS pipeline_checkpoints (
                        source_path TEXT NOT NULL,
                        page_key TEXT NOT NULL,
                        content_hash TEXT NOT NULL,
                        stage TEXT NOT NULL,
                        payload_json TEXT NOT NULL,
                        updated_at TEXT NOT NULL,
                        PRIMARY KEY (source_path, page_key)
                    )
                    """
                )
        finally:
            sconn.close()

    return summary


def _find_latest_backup(backup_dir: Path, prefix: str) -> Path | None:
    candidates = sorted(backup_dir.glob(f"{prefix}_*.sqlite.bak"))
    return candidates[-1] if candidates else None


def migrate_down(
    vault_dir: Path,
    state_db_path: Path | None = None,
    backup_timestamp: str | None = None,
    dry_run: bool = False,
) -> dict[str, Any]:
    """Restore knowledge.sqlite (and .studio_state.sqlite) from a SHA-256 verified backup."""
    vault_dir = Path(vault_dir)
    backup_dir = vault_dir / "backups"
    knowledge_db = vault_dir / "knowledge.sqlite"
    resolved_state = Path(state_db_path) if state_db_path else (vault_dir / ".studio_state.sqlite")

    if backup_timestamp:
        k_bak = backup_dir / f"knowledge_{backup_timestamp}.sqlite.bak"
        s_candidate = backup_dir / f"state_{backup_timestamp}.sqlite.bak"
        s_bak = s_candidate if s_candidate.exists() else None
    else:
        k_bak = _find_latest_backup(backup_dir, "knowledge") or Path()
        s_bak = _find_latest_backup(backup_dir, "state")

    if not k_bak.exists():
        raise FileNotFoundError(f"No knowledge backup found in {backup_dir}")

    k_sha_file = k_bak.with_suffix(".sqlite.bak.sha256")
    if k_sha_file.exists():
        expected = k_sha_file.read_text(encoding="utf-8").split()[0]
        actual = compute_sha256(k_bak)
        if actual != expected:
            raise RuntimeError(f"Corrupt backup {k_bak}: expected {expected}, got {actual}")

    restored: list[dict[str, str]] = [{"source": str(k_bak), "target": str(knowledge_db)}]
    if not dry_run:
        # Remove WAL/SHM sidecars before restoring exact pre-migration snapshot
        for sidecar in (
            knowledge_db.with_name("knowledge.sqlite-wal"),
            knowledge_db.with_name("knowledge.sqlite-shm"),
        ):
            if sidecar.exists():
                sidecar.unlink()
        shutil.copy2(k_bak, knowledge_db)

    if s_bak is not None and s_bak.exists():
        s_sha_file = s_bak.with_suffix(".sqlite.bak.sha256")
        if s_sha_file.exists():
            expected_s = s_sha_file.read_text(encoding="utf-8").split()[0]
            actual_s = compute_sha256(s_bak)
            if actual_s != expected_s:
                raise RuntimeError(f"Corrupt state backup {s_bak}: checksum mismatch")
        restored.append({"source": str(s_bak), "target": str(resolved_state)})
        if not dry_run:
            for sidecar in (
                resolved_state.with_name(f"{resolved_state.name}-wal"),
                resolved_state.with_name(f"{resolved_state.name}-shm"),
            ):
                if sidecar.exists():
                    sidecar.unlink()
            shutil.copy2(s_bak, resolved_state)

    return {
        "action": "down",
        "dry_run": dry_run,
        "restored": restored,
    }


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Reversible Kandly vault SQLite migration")
    parser.add_argument("direction", choices=["up", "down"])
    parser.add_argument("--vault-dir", type=Path, default=Path("./vault"))
    parser.add_argument("--state-db", type=Path, default=None)
    parser.add_argument("--backup-timestamp", type=str, default=None)
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args(argv)

    if args.direction == "up":
        res = migrate_up(args.vault_dir, state_db_path=args.state_db, dry_run=args.dry_run)
    else:
        res = migrate_down(
            args.vault_dir,
            state_db_path=args.state_db,
            backup_timestamp=args.backup_timestamp,
            dry_run=args.dry_run,
        )
    print(json.dumps(res, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
