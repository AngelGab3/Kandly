"""Configuration loader for studio_worker (config.yaml, models.yaml, .env)."""

from __future__ import annotations

from pathlib import Path
from typing import Any

import yaml
from dotenv import load_dotenv
from pydantic import BaseModel, Field


def find_repo_root() -> Path:
    """Resolve the My_notes repository root directory."""
    return Path(__file__).resolve().parent.parent


class SourcesConfig(BaseModel):
    collanote_dir: Path
    inbox_pdfs_dir: Path
    allow_icloud_ondemand: bool = True
    max_ondemand_mb: float = 30.0
    exclude_patterns: list[str] = Field(default_factory=list)


class StudyConfig(BaseModel):
    max_new_cards_per_day: int = 10
    interleaving_ratio: float = 0.25
    target_retention: float = 0.90


class PathsConfig(BaseModel):
    vault_dir: Path
    core_styles_dir: Path
    state_db: Path


class NotificationsConfig(BaseModel):
    digest_hour: int = 6
    digest_minute: int = 0
    app_url: str = "http://127.0.0.1:8765"
    macos_notification: bool = True


class AppConfig(BaseModel):
    repo_root: Path
    sources: SourcesConfig
    study: StudyConfig
    paths: PathsConfig
    notifications: NotificationsConfig = Field(default_factory=NotificationsConfig)


class ModelSpec(BaseModel):
    model: str
    api_base: str | None = None
    temperature: float | None = None
    max_tokens: int | None = None
    dimensions: int | None = None


class RoleConfig(BaseModel):
    primary: ModelSpec
    fallback: ModelSpec | None = None


class ModelsConfig(BaseModel):
    roles: dict[str, RoleConfig]


def _resolve_path(raw: str, root: Path) -> Path:
    expanded = Path(raw).expanduser()
    if expanded.is_absolute():
        return expanded
    return (root / expanded).resolve()


def load_app_config(repo_root: Path | None = None) -> AppConfig:
    """Load .env and config.yaml into an AppConfig instance."""
    root = (repo_root or find_repo_root()).resolve()
    env_file = root / ".env"
    if env_file.exists():
        load_dotenv(env_file, override=False)

    raw_cfg: dict[str, Any] = yaml.safe_load((root / "config.yaml").read_text(encoding="utf-8"))
    src = raw_cfg["sources"]
    paths = raw_cfg["paths"]
    study = raw_cfg.get("study", {})
    notif = raw_cfg.get("notifications", {})

    return AppConfig(
        repo_root=root,
        sources=SourcesConfig(
            collanote_dir=_resolve_path(src["collanote_dir"], root),
            inbox_pdfs_dir=_resolve_path(src["inbox_pdfs_dir"], root),
            allow_icloud_ondemand=bool(src.get("allow_icloud_ondemand", True)),
            max_ondemand_mb=float(src.get("max_ondemand_mb", 30.0)),
            exclude_patterns=list(src.get("exclude_patterns", [])),
        ),
        study=StudyConfig(**study),
        paths=PathsConfig(
            vault_dir=_resolve_path(paths["vault_dir"], root),
            core_styles_dir=_resolve_path(paths["core_styles_dir"], root),
            state_db=_resolve_path(paths["state_db"], root),
        ),
        notifications=NotificationsConfig(**notif),
    )


def load_models_config(repo_root: Path | None = None) -> ModelsConfig:
    """Load models.yaml into a ModelsConfig instance."""
    root = (repo_root or find_repo_root()).resolve()
    raw = yaml.safe_load((root / "models.yaml").read_text(encoding="utf-8"))
    return ModelsConfig(**raw)
