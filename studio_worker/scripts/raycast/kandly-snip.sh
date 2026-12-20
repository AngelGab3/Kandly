#!/usr/bin/env bash
# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Kandly Math Snip (Offline LaTeX)
# @raycast.mode silent
#
# Optional parameters:
# @raycast.icon ∑
# @raycast.packageName Kandly
# @raycast.description Recorta una fórmula y copia su LaTeX usando pix2text local.

exec "$HOME/.local/bin/kandly-snip"
