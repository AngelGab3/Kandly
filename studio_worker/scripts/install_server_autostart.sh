#!/usr/bin/env bash
set -euo pipefail

ACTION="${1:-install}"
PORT="${2:-8765}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
TEMPLATE_PATH="${SCRIPT_DIR}/com.kandly.server.plist.template"
LAUNCH_AGENTS_DIR="${HOME}/Library/LaunchAgents"
PLIST_PATH="${LAUNCH_AGENTS_DIR}/com.kandly.server.plist"
LOG_DIR="${HOME}/.kandly/logs"
LABEL="com.kandly.server"
UID_NUM="$(id -u)"

resolve_python() {
  if [[ -x "${REPO_ROOT}/studio_worker/.venv/bin/python" ]]; then
    printf "%s" "${REPO_ROOT}/studio_worker/.venv/bin/python"
    return
  fi
  if command -v python3 >/dev/null 2>&1; then
    command -v python3
    return
  fi
  echo "No se encontró Python (.venv/bin/python ni python3)." >&2
  exit 1
}

case "${ACTION}" in
  install)
    PYTHON_BIN="$(resolve_python)"
    mkdir -p "${LAUNCH_AGENTS_DIR}" "${LOG_DIR}"
    sed \
      -e "s|__PYTHON_BIN__|${PYTHON_BIN}|g" \
      -e "s|__REPO_ROOT__|${REPO_ROOT}|g" \
      -e "s|__LOG_DIR__|${LOG_DIR}|g" \
      -e "s|__PORT__|${PORT}|g" \
      "${TEMPLATE_PATH}" > "${PLIST_PATH}"

    launchctl bootout "gui/${UID_NUM}" "${PLIST_PATH}" >/dev/null 2>&1 || true
    launchctl bootstrap "gui/${UID_NUM}" "${PLIST_PATH}"
    launchctl kickstart -k "gui/${UID_NUM}/${LABEL}" >/dev/null 2>&1 || true
    echo "Auto-arranque instalado (${LABEL})."
    echo "Plist: ${PLIST_PATH}"
    echo "Logs : ${LOG_DIR}/kandly_server.out.log"
    ;;
  uninstall)
    launchctl bootout "gui/${UID_NUM}" "${PLIST_PATH}" >/dev/null 2>&1 || true
    rm -f "${PLIST_PATH}"
    echo "Auto-arranque desinstalado (${LABEL})."
    ;;
  status)
    if launchctl print "gui/${UID_NUM}/${LABEL}" >/dev/null 2>&1; then
      echo "ACTIVO (${LABEL})"
      exit 0
    else
      echo "INACTIVO (${LABEL})"
      exit 1
    fi
    ;;
  *)
    echo "Uso: $0 [install|uninstall|status] [puerto]" >&2
    exit 2
    ;;
esac
