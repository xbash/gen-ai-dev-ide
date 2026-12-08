#!/usr/bin/env bash
set -u

RUTA_LOG="${HOME}/.cache/antigravity.log"
RUTA_ESTADO="${HOME}/.cache/antigravity-status.env"

: > "${RUTA_LOG}"

buscar_pids_antigravity() {
  for directorio_pid in /proc/[0-9]*; do
    [[ -r "${directorio_pid}/exe" ]] || continue
    exe="$(readlink -f "${directorio_pid}/exe" 2>/dev/null || true)"
    case "${exe}" in
      */antigravity|*/antigravity-bin|*/antigravity-ide|*/Antigravity\ IDE/antigravity-ide)
        printf "%s\n" "${directorio_pid##*/}"
        ;;
    esac
  done
}

escribir_estado() {
  {
    echo "ANTIGRAVITY_INSTALLED=${1}"
    echo "ANTIGRAVITY_STARTED=${2}"
    echo "ANTIGRAVITY_PID=${3}"
    echo "ANTIGRAVITY_EXIT_CODE=${4}"
    echo "WSL_DETECTED=${5}"
    echo "ANTIGRAVITY_CONTINUE_IN_WSL=${ANTIGRAVITY_CONTINUE_IN_WSL:-true}"
  } > "${RUTA_ESTADO}"
}

if ! command -v antigravity >/dev/null 2>&1; then
  escribir_estado 0 0 "" 127 unknown
  echo "[antigravity-v1.0] ERROR: ejecutable no encontrado."
  exit 127
fi

WSL=0
if /usr/local/bin/detect-wsl-v1.0 >/dev/null 2>&1; then
  WSL=0
else
  codigo_salida=$?
  if [[ "${codigo_salida}" -eq 10 ]]; then
    WSL=1
  fi
fi

echo "[antigravity-v1.0] ejecutable: $(command -v antigravity)"
echo "[antigravity-v1.0] WSL detectado: ${WSL}"
echo "[antigravity-v1.0] iniciando IDE sin modificar /proc, uname ni el binario..."

if [[ "${WSL}" -eq 1 && "${ANTIGRAVITY_CONTINUE_IN_WSL:-true}" == "true" ]]; then
  echo "[antigravity-v1.0] DONT_PROMPT_WSL_INSTALL definido; Antigravity documenta esta variable en su prompt WSL."
  DONT_PROMPT_WSL_INSTALL=1 antigravity >"${RUTA_LOG}" 2>&1 &
else
  antigravity >"${RUTA_LOG}" 2>&1 &
fi
PID=$!

sleep 5

PIDS_REALES="$(buscar_pids_antigravity | tr '\n' ' ' | sed 's/[[:space:]]*$//')"
if [[ -n "${PIDS_REALES}" ]]; then
  escribir_estado 1 1 "${PIDS_REALES}" running "${WSL}"
  echo "[antigravity-v1.0] IDE continua ejecutandose con PID(s): ${PIDS_REALES}."
  exit 0
fi

wait "${PID}"
EXIT_CODE=$?

PIDS_REALES="$(buscar_pids_antigravity | tr '\n' ' ' | sed 's/[[:space:]]*$//')"
if [[ -n "${PIDS_REALES}" ]]; then
  escribir_estado 1 1 "${PIDS_REALES}" "${EXIT_CODE}" "${WSL}"
  echo "[antigravity-v1.0] IDE dejo procesos reales ejecutandose con PID(s): ${PIDS_REALES}."
  exit 0
fi

escribir_estado 1 0 "" "${EXIT_CODE}" "${WSL}"
echo "[antigravity-v1.0] IDE termino durante el arranque (exit=${EXIT_CODE})."
echo "[antigravity-v1.0] Ultimas lineas:"
tail -n 20 "${RUTA_LOG}" || true
exit "${EXIT_CODE}"
