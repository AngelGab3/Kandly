"""Unified daily orchestration: sync -> incremental ingest -> hypercorrections -> backlog -> digest."""

from __future__ import annotations

from dataclasses import asdict
from typing import Any

import structlog

from studio_worker.adapters.anki_exporter import export_anki_apkg
from studio_worker.adapters.collanote_reader import scan_sources
from studio_worker.adapters.digest_notifier import send_morning_digest
from studio_worker.adapters.llm_router import LlmPort
from studio_worker.adapters.state_store import StateStore
from studio_worker.adapters.supabase_client import SupabaseSyncClient
from studio_worker.adapters.vault_sqlite import VaultRepository
from studio_worker.config import AppConfig
from studio_worker.services.hypercorrection import resolve_pending_hypercorrections
from studio_worker.services.pipeline import process_notebook

logger = structlog.get_logger(__name__)


def run_daily_cycle(
    cfg: AppConfig,
    router: LlmPort,
    vault: VaultRepository,
    state_db: StateStore,
    skip_ingest: bool = False,
    dry_run_email: bool = False,
    skip_sync: bool = False,
    max_cards_per_notebook: int = 3,
) -> dict[str, Any]:
    """Run the daily consolidation loop idempotently while respecting daily card budgets."""
    sync_client = SupabaseSyncClient()
    summary: dict[str, Any] = {
        "supabase_pull": None,
        "ingested_notebooks": [],
        "hypercorrections_resolved": [],
        "backlog_promoted": [],
        "supabase_push": None,
        "anki_export": None,
        "digest": None,
    }

    if sync_client.is_configured and not skip_sync:
        summary["supabase_pull"] = sync_client.pull_reviews(vault)

    if not skip_ingest:
        items = scan_sources(cfg, state_db=state_db, include_excluded=False)
        for it in items:
            if it.status != "local_ready" or not it.changed_pages:
                continue
            remaining_budget = max(
                0, cfg.study.max_new_cards_per_day - vault.count_active_cards_released_today()
            )
            if remaining_budget == 0:
                break
            page_indices: list[int] = []
            for pkey in it.changed_pages[:2]:
                if pkey.endswith(".cpage") and pkey[:-6].isdigit():
                    page_indices.append(int(pkey[:-6]))
                elif pkey.startswith("pdf_page_"):
                    page_indices.append(int(pkey.split("_")[-1]))
            if not page_indices:
                continue
            proc = process_notebook(
                query=it.path.name,
                cfg=cfg,
                router=router,
                vault=vault,
                state_db=state_db,
                pages=page_indices,
                max_cards=min(max_cards_per_notebook, remaining_budget),
                force=False,
            )
            summary["ingested_notebooks"].append(asdict(proc))

    summary["hypercorrections_resolved"] = resolve_pending_hypercorrections(
        cfg=cfg,
        router=router,
        vault=vault,
        limit=3,
    )

    remaining = max(0, cfg.study.max_new_cards_per_day - vault.count_active_cards_released_today())
    if remaining > 0:
        summary["backlog_promoted"] = vault.promote_backlog_cards(remaining)

    if sync_client.is_configured and not skip_sync:
        summary["supabase_push"] = sync_client.push_all(vault)

    anki_path = cfg.paths.vault_dir / "exports" / "kandly_study.apkg"
    summary["anki_export"] = export_anki_apkg(vault, anki_path)

    summary["digest"] = send_morning_digest(
        cfg=cfg,
        vault=vault,
        run_summary=summary,
        dry_run=dry_run_email,
    )
    logger.info(
        "daily_cycle_completed",
        ingested=len(summary["ingested_notebooks"]),
        hypercorrections=len(summary["hypercorrections_resolved"]),
        backlog_promoted=len(summary["backlog_promoted"]),
    )
    return summary
