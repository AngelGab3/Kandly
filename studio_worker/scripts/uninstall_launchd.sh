#!/usr/bin/env bash
set -euo pipefail

PLIST_DEST="$HOME/Library/LaunchAgents/com.kandly.daily.plist"
launchctl bootout "gui/$(id -u)/com.kandly.daily" 2>/dev/null || true
if [[ -f "$PLIST_DEST" ]]; then
  rm -f "$PLIST_DEST"
  echo "Removed $PLIST_DEST"
else
  echo "LaunchAgent not installed."
fi
