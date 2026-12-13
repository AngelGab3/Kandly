"""Reactive Smart Mac Vault Daemon: Finder -> iPad PDF readings flow + Obsidian/PDF materializer + Git Time Machine."""

from __future__ import annotations

import time
from pathlib import Path
from typing import Any

import structlog

from studio_worker.adapters.collanote_importer import import_pdf_to_studio
from studio_worker.adapters.llm_router import LlmPort
from studio_worker.adapters.obsidian_pdf_materializer import (
    SUBJECT_FOLDER_MAP,
    materialize_notebook,
)
from studio_worker.adapters.vault_git import VaultTimeMachine
from studio_worker.adapters.vault_sqlite import VaultRepository
from studio_worker.config import AppConfig

logger = structlog.get_logger(__name__)

_FOLDER_TO_SUBJECT = {v.lower(): k for k, v in SUBJECT_FOLDER_MAP.items()}


def ensure_readings_directories(vault_dir: Path) -> list[Path]:
    """Ensure vault/notebooks/<Subject>/readings/ folders exist in Finder for dropping PDFs."""
    created: list[Path] = []
    for folder_name in SUBJECT_FOLDER_MAP.values():
        d = vault_dir / "notebooks" / folder_name / "readings"
        d.mkdir(parents=True, exist_ok=True)
        created.append(d)
    return created


def _subject_from_readings_path(pdf_path: Path, vault_dir: Path) -> str | None:
    try:
        rel = pdf_path.resolve().relative_to((vault_dir / "notebooks").resolve())
        parts = rel.parts
        if len(parts) >= 2 and parts[1].lower() == "readings":
            return _FOLDER_TO_SUBJECT.get(parts[0].lower(), "interdisciplinary")
    except ValueError:
        pass
    return None


def scan_and_ingest_readings_once(
    cfg: AppConfig,
    vault: VaultRepository,
    router: LlmPort | None = None,
) -> dict[str, Any]:
    """Scan vault/notebooks/<Subject>/readings/*.pdf and inbox_pdfs/**/*.pdf and register new PDFs as Kandly notebooks."""
    ensure_readings_directories(cfg.paths.vault_dir)

    candidates: list[tuple[Path, str | None]] = []

    # 1. vault/notebooks/<Subject>/readings/*.pdf
    nb_root = cfg.paths.vault_dir / "notebooks"
    if nb_root.exists():
        for pdf_path in sorted(nb_root.rglob("readings/*.pdf")):
            if pdf_path.is_file():
                candidates.append((pdf_path, _subject_from_readings_path(pdf_path, cfg.paths.vault_dir)))

    # 2. inbox_pdfs/**/*.pdf
    inbox_root = cfg.sources.inbox_pdfs_dir
    if inbox_root.exists():
        for pdf_path in sorted(inbox_root.rglob("*.pdf")):
            if pdf_path.is_file():
                candidates.append((pdf_path, None))

    imported: list[dict[str, Any]] = []
    skipped = 0
    errors: list[str] = []

    for pdf_path, forced_subject in candidates:
        try:
            res = import_pdf_to_studio(
                pdf_path=pdf_path,
                vault=vault,
                subject_area=forced_subject,
                source_type="pdf_reading",
                commit_time_machine=False,
                router=router,
            )
            if res.get("already_registered"):
                skipped += 1
            else:
                nb = res["notebook"]
                imported.append(
                    {
                        "notebook_id": nb["id"],
                        "title": nb["title"],
                        "subject_area": nb["subject_area"],
                        "pages": res["imported_pages"],
                        "source_pdf": str(pdf_path),
                    }
                )
        except Exception as exc:
            errors.append(f"{pdf_path.name}: {exc}")

    commit_hash: str | None = None
    if imported:
        tm = VaultTimeMachine(cfg.paths.vault_dir)
        tm.ensure_initialized()
        commit = tm.snapshot(
            f"feat(readings): ingest {len(imported)} Finder PDF(s) for iPad annotation"
        )
        commit_hash = commit.commit_hash if commit else None

    return {
        "imported_count": len(imported),
        "skipped_existing": skipped,
        "imported": imported,
        "errors": errors,
        "snapshot_commit": commit_hash,
    }


def materialize_all_notebooks(
    cfg: AppConfig,
    vault: VaultRepository,
    generate_pdf: bool = True,
    commit_snapshot: bool = True,
) -> dict[str, Any]:
    """Re-materialize all Studio notebooks into Finder/Obsidian and optionally take a Git snapshot."""
    notebooks = vault.list_studio_notebooks()
    materialized_list: list[dict[str, str]] = []
    for nb in notebooks:
        res = materialize_notebook(vault, nb["id"], generate_pdf=generate_pdf)
        materialized_list.append(res)

    commit_hash: str | None = None
    if commit_snapshot:
        tm = VaultTimeMachine(cfg.paths.vault_dir)
        tm.ensure_initialized()
        commit = tm.snapshot(f"chore(vault): materialize {len(materialized_list)} notebook(s)")
        commit_hash = commit.commit_hash if commit else None

    return {
        "count": len(materialized_list),
        "notebooks": materialized_list,
        "snapshot_commit": commit_hash,
    }


def run_vault_daemon(
    cfg: AppConfig,
    poll_interval_seconds: float = 3.0,
    router: LlmPort | None = None,
) -> None:
    """Run continuous Smart Mac Vault watcher for Finder readings -> iPad & Obsidian sync."""
    ensure_readings_directories(cfg.paths.vault_dir)
    tm = VaultTimeMachine(cfg.paths.vault_dir)
    tm.ensure_initialized()

    watch_paths = [cfg.paths.vault_dir / "notebooks"]
    if cfg.sources.inbox_pdfs_dir.exists():
        watch_paths.append(cfg.sources.inbox_pdfs_dir)

    logger.info("kandly_vault_daemon_started", watch_paths=[str(p) for p in watch_paths])

    # Initial sweep on startup
    vault = VaultRepository(cfg.paths.vault_dir)
    try:
        res = scan_and_ingest_readings_once(cfg, vault, router=router)
        if res["imported_count"] > 0:
            logger.info("kandly_readings_ingested", count=res["imported_count"])
    finally:
        vault.close()

    try:
        from watchfiles import watch

        for _changes in watch(*[str(p) for p in watch_paths]):
            v = VaultRepository(cfg.paths.vault_dir)
            try:
                res = scan_and_ingest_readings_once(cfg, v, router=router)
                if res["imported_count"] > 0:
                    logger.info("kandly_readings_ingested", count=res["imported_count"])
            finally:
                v.close()
    except KeyboardInterrupt:
        logger.info("kandly_vault_daemon_stopped")
    except ImportError:
        while True:
            time.sleep(poll_interval_seconds)
            v = VaultRepository(cfg.paths.vault_dir)
            try:
                scan_and_ingest_readings_once(cfg, v, router=router)
            finally:
                v.close()
