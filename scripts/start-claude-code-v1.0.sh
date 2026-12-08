#!/usr/bin/env bash
set -u

RUTA_LOG="${HOME}/.cache/claude-code.log"
RUTA_ESTADO="${HOME}/.cache/claude-code-status.env"

: > "${RUTA_LOG}"

buscar_pids_terminal() {
  for directorio_pid in /proc/[0-9]*; do
    [[ -r "${directorio_pid}/exe" ]] || continue
    exe="$(readlink -f "${directorio_pid}/exe" 2>/dev/null || true)"
    case "${exe}" in
      */xfce4-terminal)
        printf "%s\n" "${directorio_pid##*/}"
        ;;
    esac
  done
}

escribir_estado() {
  {
    echo "CLAUDE_CODE_INSTALLED=${1}"
    echo "CLAUDE_CODE_STARTED=${2}"
    echo "CLAUDE_CODE_PID=${3}"
    echo "CLAUDE_CODE_EXIT_CODE=${4}"
  } > "${RUTA_ESTADO}"
}

# Claude Code se inicia preferentemente en un terminal XFCE
if ! command -v claude >/dev/null 2>&1; then
  escribir_estado 0 0 "" 127
  echo "[claude-code-v1.0] ERROR: claude no encontrado."
  exit 127
fi

if ! command -v xfce4-terminal >/dev/null 2>&1; then
  escribir_estado 1 0 "" 127
  echo "[claude-code-v1.0] ERROR: xfce4-terminal no encontrado."
  exit 127
fi

echo "[claude-code-v1.0] ejecutable: $(command -v claude)"
echo "[claude-code-v1.0] Claude Code listo. Se recomienda abrir una terminal XFCE y ejecutar: claude"
echo "[claude-code-v1.0] Iniciando terminal con Claude Code en /workspace..."

xfce4-terminal \
  --title="Claude Code" \
  --working-directory=/workspace \
  --command="bash -c 'echo \"Bienvenido a Claude Code. Escribe claude para iniciar.\"; bash'" \
  >"${RUTA_LOG}" 2>&1 &
PID=$!

sleep 2

if kill -0 "${PID}" 2>/dev/null; then
  escribir_estado 1 1 "${PID}" running
  echo "[claude-code-v1.0] Terminal de Claude Code activa con PID: ${PID}."
  exit 0
fi

wait "${PID}"
EXIT_CODE=$?

PIDS_REALES="$(buscar_pids_terminal | tr '\n' ' ' | sed 's/[[:space:]]*$//')"
if [[ "${EXIT_CODE}" -eq 0 && -n "${PIDS_REALES}" ]]; then
  escribir_estado 1 1 "${PIDS_REALES}" "${EXIT_CODE}"
  echo "[claude-code-v1.0] Terminal de Claude Code activa en instancia compartida con PID(s): ${PIDS_REALES}."
  exit 0
fi

escribir_estado 1 0 "" "${EXIT_CODE}"
echo "[claude-code-v1.0] Terminal termino (exit=${EXIT_CODE})."
exit "${EXIT_CODE}"
