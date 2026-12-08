#!/usr/bin/env bash
set -u

RUTA_LOG="${HOME}/.cache/vscode.log"
RUTA_ESTADO="${HOME}/.cache/vscode-status.env"

: > "${RUTA_LOG}"

buscar_pids_vscode() {
  for directorio_pid in /proc/[0-9]*; do
    [[ -r "${directorio_pid}/exe" ]] || continue
    exe="$(readlink -f "${directorio_pid}/exe" 2>/dev/null || true)"
    case "${exe}" in
      */code)
        printf "%s\n" "${directorio_pid##*/}"
        ;;
    esac
  done
}

escribir_estado() {
  {
    echo "VSCODE_INSTALLED=${1}"
    echo "VSCODE_STARTED=${2}"
    echo "VSCODE_PID=${3}"
    echo "VSCODE_EXIT_CODE=${4}"
  } > "${RUTA_ESTADO}"
}

if ! command -v code >/dev/null 2>&1; then
  escribir_estado 0 0 "" 127
  echo "[vscode-v1.0] ERROR: VSCode (code) no encontrado."
  exit 127
fi

echo "[vscode-v1.0] ejecutable: $(command -v code)"
echo "[vscode-v1.0] iniciando VSCode en /workspace..."

DONT_PROMPT_WSL_INSTALL=1 code --disable-gpu --no-sandbox /workspace >"${RUTA_LOG}" 2>&1 &
PID=$!

sleep 3

PIDS_REALES="$(buscar_pids_vscode | tr '\n' ' ' | sed 's/[[:space:]]*$//')"
if [[ -n "${PIDS_REALES}" ]]; then
  escribir_estado 1 1 "${PIDS_REALES}" running
  echo "[vscode-v1.0] VSCode continua ejecutandose con PID(s): ${PIDS_REALES}."
  exit 0
fi

wait "${PID}"
EXIT_CODE=$?

PIDS_REALES="$(buscar_pids_vscode | tr '\n' ' ' | sed 's/[[:space:]]*$//')"
if [[ -n "${PIDS_REALES}" ]]; then
  escribir_estado 1 1 "${PIDS_REALES}" "${EXIT_CODE}"
  echo "[vscode-v1.0] VSCode dejo procesos reales ejecutandose con PID(s): ${PIDS_REALES}."
  exit 0
fi

escribir_estado 1 0 "" "${EXIT_CODE}"
echo "[vscode-v1.0] VSCode termino durante el arranque (exit=${EXIT_CODE})."
echo "[vscode-v1.0] Ultimas lineas:"
tail -n 20 "${RUTA_LOG}" || true
exit "${EXIT_CODE}"
