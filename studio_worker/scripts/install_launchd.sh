#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
PYTHON_BIN="$REPO_ROOT/studio_worker/.venv/bin/python"
TEMPLATE="$SCRIPT_DIR/com.kandly.daily.plist.template"
LOG_DIR="$REPO_ROOT/vault/logs"
PLIST_DEST="$HOME/Library/LaunchAgents/com.kandly.daily.plist"

HOUR="${KANDLY_DIGEST_HOUR:-6}"
MINUTE="${KANDLY_DIGEST_MINUTE:-0}"
DRY_RUN=false

if [[ "${1:-}" == "--dry-run" ]]; then
  DRY_RUN=true
fi

mkdir -p "$LOG_DIR"

if [[ "$DRY_RUN" == "true" ]]; then
  OUT_PLIST="$(mktemp /tmp/com.kandly.daily.XXXXXX.plist)"
else
  mkdir -p "$HOME/Library/LaunchAgents"
  OUT_PLIST="$PLIST_DEST"
fi

"$PYTHON_BIN" - <<PY
from pathlib import Path
tpl = Path("$TEMPLATE").read_text(encoding="utf-8")
rendered = (
    tpl.replace("__PYTHON_BIN__", "$PYTHON_BIN")
       .replace("__REPO_ROOT__", "$REPO_ROOT")
       .replace("__LOG_DIR__", "$LOG_DIR")
       .replace("__HOUR__", str(int("$HOUR")))
       .replace("__MINUTE__", str(int("$MINUTE")))
)
Path("$OUT_PLIST").write_text(rendered, encoding="utf-8")
PY

plutil -lint "$OUT_PLIST"

if [[ "$DRY_RUN" == "true" ]]; then
  echo "Dry-run validated plist at $OUT_PLIST (not installed to LaunchAgents)."
  rm -f "$OUT_PLIST"
  exit 0
fi

launchctl bootout "gui/$(id -u)/com.kandly.daily" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$OUT_PLIST"
echo "Installed and loaded LaunchAgent com.kandly.daily (daily at ${HOUR}:$(printf '%02d' "$MINUTE"))."
