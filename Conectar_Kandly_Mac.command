#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${REPO_ROOT}"

PORT="${KANDLY_PORT:-8765}"
AUTOSTART_SCRIPT="${REPO_ROOT}/studio_worker/scripts/install_server_autostart.sh"

if [[ -x "${REPO_ROOT}/studio_worker/.venv/bin/python" ]]; then
  PYTHON_BIN="${REPO_ROOT}/studio_worker/.venv/bin/python"
elif command -v python3 >/dev/null 2>&1; then
  PYTHON_BIN="$(command -v python3)"
else
  echo "Error: no se encontró Python para iniciar Kandly."
  read -r -p "Presiona Enter para cerrar..." _
  exit 1
fi

export PYTHONPATH="${REPO_ROOT}"

print_qr_only() {
  "${PYTHON_BIN}" - "${PORT}" <<'PY'
import sys
from studio_worker.adapters.terminal_qr import (
    build_kandly_connect_uri,
    get_lan_ipv4,
    render_qr_terminal,
)
from studio_worker.services.pencil_bridge import get_or_create_bridge_token

port = int(sys.argv[1])
ip = get_lan_ipv4()
token = get_or_create_bridge_token()
uri = build_kandly_connect_uri(ip, port, token=token)
print("\n" + "=" * 54)
print("  Kandly conectado en segundo plano")
print(f"  URL local : http://{ip}:{port}")
print("  Bonjour   : _kandly._tcp activo")
print("  Escanea este QR en Kandly -> Ajustes:")
print("=" * 54)
print(render_qr_terminal(uri))
print(f"  Enlace QR : {uri}")
print("=" * 54 + "\n")
PY
}

is_port_busy() {
  "${PYTHON_BIN}" - "${PORT}" <<'PY'
import socket, sys
s = socket.socket()
s.settimeout(0.5)
try:
    s.connect(("127.0.0.1", int(sys.argv[1])))
    sys.exit(0)
except OSError:
    sys.exit(1)
finally:
    s.close()
PY
}

clear || true
echo "======================================================"
echo "  Kandly · Conexión local rápida con tu iPad (Wi-Fi)"
echo "======================================================"
echo ""
if is_port_busy; then
  echo "Estado actual: el servidor ya está escuchando en el puerto ${PORT}."
  print_qr_only
fi
echo "Elige una opción:"
echo "  [1] Iniciar servidor ahora y mostrar QR (se cierra al cerrar esta ventana)"
echo "  [A] Activar auto-arranque en segundo plano al encender la Mac + mostrar QR"
echo "  [D] Desactivar auto-arranque en segundo plano"
echo "  [Q] Salir"
echo ""
read -r -p "Opción [1/A/D/Q] (Enter = 1): " CHOICE
CHOICE="${CHOICE:-1}"

case "${CHOICE}" in
  1)
    if is_port_busy; then
      echo ""
      echo "Ya hay un servidor Kandly corriendo en el puerto ${PORT}."
      print_qr_only
      read -r -p "Presiona Enter para cerrar..." _
      exit 0
    fi
    exec "${PYTHON_BIN}" -m studio_worker.cli serve-local --host 0.0.0.0 --port "${PORT}"
    ;;
  A|a)
    echo ""
    bash "${AUTOSTART_SCRIPT}" install "${PORT}"
    sleep 1
    print_qr_only
    echo "Listo. Kandly ya arrancará automáticamente cada vez que prendas tu Mac."
    read -r -p "Presiona Enter para cerrar esta ventana..." _
    ;;
  D|d)
    echo ""
    bash "${AUTOSTART_SCRIPT}" uninstall "${PORT}"
    read -r -p "Presiona Enter para cerrar..." _
    ;;
  Q|q)
    exit 0
    ;;
  *)
    echo "Opción no reconocida."
    read -r -p "Presiona Enter para cerrar..." _
    exit 1
    ;;
esac
