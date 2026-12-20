#!/usr/bin/env bash
# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Kandly Dictate (Offline Whisper)
# @raycast.mode silent
#
# Optional parameters:
# @raycast.icon 🎙
# @raycast.packageName Kandly
# @raycast.description Inicia/detiene dictado técnico offline con mlx-whisper.

exec "$HOME/.local/bin/kandly-dictate"
