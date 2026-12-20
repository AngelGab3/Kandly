#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
VAULT_DIR="${REPO_ROOT}/vault"
NOTES_KANDLY_DIR="${HOME}/Notes/Kandly"

mkdir -p "${NOTES_KANDLY_DIR}"

link_dir() {
  local src="$1"
  local dst="$2"
  mkdir -p "${src}"
  if [[ -L "${dst}" ]]; then
    local current
    current="$(readlink "${dst}")"
    if [[ "${current}" == "${src}" ]]; then
      echo "OK (ya enlazado): ${dst} -> ${src}"
      return 0
    fi
    rm "${dst}"
  elif [[ -e "${dst}" ]]; then
    echo "ERROR: ${dst} existe y no es un symlink. Abortando para no sobrescribir datos." >&2
    exit 1
  fi
  ln -s "${src}" "${dst}"
  echo "Enlazado: ${dst} -> ${src}"
}

link_dir "${VAULT_DIR}/notebooks" "${NOTES_KANDLY_DIR}/notebooks"
link_dir "${VAULT_DIR}/concepts" "${NOTES_KANDLY_DIR}/concepts"
