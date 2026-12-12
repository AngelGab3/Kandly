"""Direct launchd / Python entrypoint for the daily consolidation cycle."""

from __future__ import annotations

import json

from studio_worker.adapters.llm_router import ModelRouter
from studio_worker.adapters.state_store import StateStore
from studio_worker.adapters.vault_sqlite import VaultRepository
from studio_worker.config import load_app_config
from studio_worker.services.daily_cycle import run_daily_cycle


def main() -> int:
    cfg = load_app_config()
    router = ModelRouter()
    vault = VaultRepository(cfg.paths.vault_dir)
    state_db = StateStore(cfg.paths.state_db)
    try:
        res = run_daily_cycle(cfg=cfg, router=router, vault=vault, state_db=state_db)
        print(json.dumps(res, indent=2, ensure_ascii=False))
        return 0
    finally:
        vault.close()
        state_db.close()


if __name__ == "__main__":
    raise SystemExit(main())
