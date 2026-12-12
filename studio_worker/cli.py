"""Thin CLI compatibility shim preserving `python -m studio_worker.cli` and launchd."""

from __future__ import annotations

from studio_worker.entrypoints.cli import app

if __name__ == "__main__":
    app()
