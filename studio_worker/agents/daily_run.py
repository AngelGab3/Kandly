"""Unified daily orchestration: sync -> incremental ingest -> hypercorrections -> backlog -> digest."""

from __future__ import annotations

from dataclasses import asdict
from typing import Any

from studio_worker.agents.hypercorrection import resolve_pending_hypercorrections
from studio_worker.agents.pipeline import process_notebook
from studio_worker.agents.router import ModelRouter
from studio_worker.config import AppConfig
from studio_worker.db.local_vault import LocalVault
from studio_worker.export.anki_exporter import export_anki_apkg
from studio_worker.ingest.collanote import scan_sources
from studio_worker.ingest.state_db import StateDB
from studio_worker.sync.notifier import send_morning_digest
from studio_worker.sync.supabase_sync import SupabaseSyncClient


def run_daily_cycle(
    cfg: AppConfig,
    router: ModelRouter,
    vault: LocalVault,
    state_db: StateDB,
    skip_ingest: bool = False,
    dry_run_email: bool = False,
    skip_sync: bool = False,
    max_cards_per_notebook: int = 3,
) -> dict[str, Any]:
    """Run the full daily consolidation loop cleanly and idempotently."""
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

    # 1. Pull remote iPad/iOS reviews first
    if sync_client.is_configured and not skip_sync:
        summary["supabase_pull"] = sync_client.pull_reviews(vault)

    # 2. Incremental ingestion of changed pages (respecting daily card budget)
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

    # 3. Resolve high-confidence errors with targeted visual counterexamples
    summary["hypercorrections_resolved"] = resolve_pending_hypercorrections(
        cfg=cfg,
        router=router,
        vault=vault,
        limit=3,
    )

    # 4. Promote backlog cards if daily active budget still has room
    remaining = max(0, cfg.study.max_new_cards_per_day - vault.count_active_cards_released_today())
    if remaining > 0:
        summary["backlog_promoted"] = vault.promote_backlog_cards(remaining)

    # 5. Push updated cards, SVGs, and FSRS states to Supabase
    if sync_client.is_configured and not skip_sync:
        summary["supabase_push"] = sync_client.push_all(vault)

    # 6. Refresh open Anki backup
    anki_path = cfg.paths.vault_dir / "exports" / "kandly_study.apkg"
    summary["anki_export"] = export_anki_apkg(vault, anki_path)

    # 7. Generate & send morning digest
    summary["digest"] = send_morning_digest(
        cfg=cfg,
        vault=vault,
        run_summary=summary,
        dry_run=dry_run_email,
    )
    return summary
