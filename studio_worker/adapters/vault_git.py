"""Isolated Git Time Machine dedicated exclusively to My_notes/vault/.

Never interacts with the parent Kandly source repository: every git invocation pins
`GIT_DIR=<vault>/.git`, `GIT_WORK_TREE=<vault>`, and `cwd=<vault>`.
"""

from __future__ import annotations

import json
import os
import re
import subprocess
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

_COMMIT_HASH_RE = re.compile(r"^[0-9a-fA-F]{4,40}$")


@dataclass(slots=True)
class VaultCommit:
    commit_hash: str
    short_hash: str
    timestamp: str
    message: str
    files_changed: list[str] = field(default_factory=list)


_VAULT_GITIGNORE = """# Transient SQLite binaries & runtime logs (open formats .knote.json/.md/.tex/.pdf/.svg are tracked)
*.sqlite
*.sqlite-wal
*.sqlite-shm
.studio_state.sqlite*
logs/
ingested_previews/
backups/
.DS_Store
"""


class VaultTimeMachine:
    """Automatic, silent Git versioning and safe rollback for Kandly vault notes."""

    def __init__(self, vault_dir: Path) -> None:
        self.vault_dir = Path(vault_dir).resolve()
        self.git_dir = self.vault_dir / ".git"

    def _git_env(self) -> dict[str, str]:
        env = dict(os.environ)
        env["GIT_DIR"] = str(self.git_dir)
        env["GIT_WORK_TREE"] = str(self.vault_dir)
        env.setdefault("GIT_AUTHOR_NAME", "Kandly Time Machine")
        env.setdefault("GIT_AUTHOR_EMAIL", "timemachine@kandly.local")
        env.setdefault("GIT_COMMITTER_NAME", "Kandly Time Machine")
        env.setdefault("GIT_COMMITTER_EMAIL", "timemachine@kandly.local")
        return env

    def _run_git(self, args: list[str], check: bool = True) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            ["git", *args],
            cwd=str(self.vault_dir),
            env=self._git_env(),
            capture_output=True,
            text=True,
            check=check,
        )

    @property
    def is_initialized(self) -> bool:
        return (self.git_dir / "HEAD").exists()

    def ensure_initialized(self) -> None:
        self.vault_dir.mkdir(parents=True, exist_ok=True)
        gitignore = self.vault_dir / ".gitignore"
        if not gitignore.exists():
            gitignore.write_text(_VAULT_GITIGNORE, encoding="utf-8")

        if not self.is_initialized:
            subprocess.run(
                ["git", "init", "-b", "main"],
                cwd=str(self.vault_dir),
                capture_output=True,
                text=True,
                check=True,
            )
            self._run_git(["config", "user.name", "Kandly Time Machine"])
            self._run_git(["config", "user.email", "timemachine@kandly.local"])
            self._run_git(["config", "core.quotepath", "false"])
            # Stage ONLY .gitignore for the genesis commit so pending user files receive their real semantic commit message
            self._run_git(["add", ".gitignore"])
            self._run_git(["commit", "-m", "chore(vault): initialize Kandly Time Machine", "--no-gpg-sign"])

    def snapshot(self, message: str) -> VaultCommit | None:
        """Stage vault changes and commit silently if anything changed."""
        if not self.is_initialized:
            self.ensure_initialized()

        self._run_git(["add", "-A"])
        status = self._run_git(["status", "--porcelain"])
        if not status.stdout.strip():
            return None

        self._run_git(["commit", "-m", message, "--no-gpg-sign"])
        history = self.list_history(limit=1)
        return history[0] if history else None

    def list_history(
        self,
        limit: int = 30,
        path_filter: str | None = None,
    ) -> list[VaultCommit]:
        if not self.is_initialized:
            return []

        cmd = [
            "log",
            f"-n{max(1, limit)}",
            "--date=iso-strict",
            "--pretty=format:%H%x1f%h%x1f%aI%x1f%s",
            "--name-only",
        ]
        if path_filter:
            cmd.extend(["--", path_filter])

        proc = self._run_git(cmd, check=False)
        if proc.returncode != 0 or not proc.stdout.strip():
            return []

        commits: list[VaultCommit] = []
        current: VaultCommit | None = None
        for line in proc.stdout.splitlines():
            if "\x1f" in line:
                parts = line.split("\x1f", 3)
                if len(parts) == 4:
                    current = VaultCommit(
                        commit_hash=parts[0],
                        short_hash=parts[1],
                        timestamp=parts[2],
                        message=parts[3],
                        files_changed=[],
                    )
                    commits.append(current)
            elif line.strip() and current is not None:
                current.files_changed.append(line.strip())
        return commits

    def _validate_commit_hash(self, commit_hash: str) -> str:
        clean = commit_hash.strip()
        if not _COMMIT_HASH_RE.match(clean):
            raise ValueError(f"Invalid Git commit hash: '{commit_hash}'")
        return clean

    def _validate_rel_path(self, rel_path: str) -> str:
        normalized = rel_path.replace("\\", "/").strip("/")
        if not normalized or ".." in Path(normalized).parts:
            raise ValueError(f"Invalid relative vault path: '{rel_path}'")
        resolved = (self.vault_dir / normalized).resolve()
        if not resolved.is_relative_to(self.vault_dir):
            raise ValueError(f"Path escapes vault directory: '{rel_path}'")
        return normalized

    def find_notebook_rel_dir_in_commit(
        self,
        commit_hash: str,
        notebook_id: str,
    ) -> str | None:
        """Locate a notebook's vault directory inside a historical commit (supports restoring deleted notebooks)."""
        if not self.is_initialized:
            return None
        clean_hash = self._validate_commit_hash(commit_hash)
        proc = self._run_git(
            ["ls-tree", "-r", "--name-only", clean_hash, "--", "notebooks"],
            check=False,
        )
        if proc.returncode != 0:
            return None
        for rel in proc.stdout.splitlines():
            rel_s = rel.strip()
            if not rel_s.endswith("/notebook.knote.json"):
                continue
            try:
                raw = self.read_file_at_commit(clean_hash, rel_s)
                doc = json.loads(raw.decode("utf-8"))
                if str(doc.get("id")) == notebook_id:
                    return rel_s[: -len("/notebook.knote.json")]
            except Exception:
                continue
        return None

    def read_file_at_commit(self, commit_hash: str, rel_path: str) -> bytes:
        if not self.is_initialized:
            raise RuntimeError("Vault Time Machine repository is not initialized")
        clean_hash = self._validate_commit_hash(commit_hash)
        normalized = self._validate_rel_path(rel_path)
        proc = subprocess.run(
            ["git", "show", f"{clean_hash}:{normalized}"],
            cwd=str(self.vault_dir),
            env=self._git_env(),
            capture_output=True,
            check=False,
        )
        if proc.returncode != 0:
            err = proc.stderr.decode("utf-8", errors="replace").strip()
            raise FileNotFoundError(f"Could not read '{normalized}' at commit '{clean_hash}': {err}")
        return proc.stdout

    def restore_notebook_from_commit(
        self,
        commit_hash: str,
        notebook_rel_dir: str,
        page_index: int | None = None,
        auto_commit: bool = True,
    ) -> dict[str, Any]:
        """Safely restore a notebook or single page from a Git commit.

        Always takes a pre-restore backup snapshot first so zero work is ever lost.
        """
        if not self.is_initialized:
            raise RuntimeError("Vault Time Machine repository is not initialized")

        clean_hash = self._validate_commit_hash(commit_hash)
        rel_dir = self._validate_rel_path(notebook_rel_dir)
        knote_rel = f"{rel_dir}/notebook.knote.json"

        # 1. Pre-restore safety snapshot
        backup = self.snapshot(f"backup(time-machine): pre-restore before {clean_hash[:8]} ({rel_dir})")

        # 2. Read target historical notebook.knote.json
        old_bytes = self.read_file_at_commit(clean_hash, knote_rel)
        old_doc = json.loads(old_bytes.decode("utf-8"))

        target_knote_path = self.vault_dir / knote_rel
        target_knote_path.parent.mkdir(parents=True, exist_ok=True)
        restored_files: list[str] = []

        if page_index is None:
            # Full notebook directory checkout from historical commit
            proc = self._run_git(["checkout", clean_hash, "--", rel_dir], check=False)
            if proc.returncode == 0:
                restored_files.append(rel_dir)
            else:
                target_knote_path.write_bytes(old_bytes)
                restored_files.append(knote_rel)
            final_doc = old_doc
        else:
            # Single-page surgical restore inside current notebook.knote.json
            old_pages = list(old_doc.get("pages") or [])
            match_pages = [p for p in old_pages if int(p.get("page_index", -1)) == page_index]
            if not match_pages:
                raise IndexError(f"Page index {page_index} not found in commit {clean_hash[:8]}")
            restored_page = match_pages[0]

            if target_knote_path.exists():
                cur_doc = json.loads(target_knote_path.read_text(encoding="utf-8"))
            else:
                cur_doc = dict(old_doc)
                cur_doc["pages"] = []

            cur_pages = [
                p for p in list(cur_doc.get("pages") or []) if int(p.get("page_index", -1)) != page_index
            ]
            cur_pages.append(restored_page)
            cur_pages.sort(key=lambda p: int(p.get("page_index", 0)))
            cur_doc["pages"] = cur_pages
            cur_doc["page_count"] = len(cur_pages)
            target_knote_path.write_text(
                json.dumps(cur_doc, indent=2, ensure_ascii=False) + "\n",
                encoding="utf-8",
            )
            restored_files.append(knote_rel)
            final_doc = cur_doc

        after: VaultCommit | None = None
        if auto_commit:
            after = self.snapshot(
                f"restore(time-machine): {rel_dir}"
                + (f" page {page_index}" if page_index is not None else "")
                + f" from {clean_hash[:8]}"
            )
        return {
            "backup_commit": backup.commit_hash if backup else None,
            "restored_commit": after.commit_hash if after else clean_hash,
            "restored_files": restored_files,
            "document": final_doc,
        }
