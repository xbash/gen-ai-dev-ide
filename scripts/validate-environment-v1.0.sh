#!/usr/bin/env bash
set -u

echo "=== AI Dev IDE / Podman v1.0 ==="
echo

echo "[1] Identidad"
id
echo

echo "[2] Sistema operativo de userspace"
grep -E '^(PRETTY_NAME|VERSION_ID)=' /etc/os-release || true
echo

echo "[3] Kernel compartido"
uname -a
cat /proc/version
echo

echo "[4] Deteccion explicita de WSL"
if /usr/local/bin/detect-wsl-v1.0; then
  echo "detectar-wsl salida=0"
else
  codigo_salida=$?
  echo "detectar-wsl salida=${codigo_salida}"
fi
echo

echo "[5] Binarios de herramientas IA"
ESTADO_VALIDACION=0
for cmd in code claude antigravity agy codex node npm; do
  if command -v "$cmd" >/dev/null 2>&1; then
    if [[ "$cmd" == "code" || "$cmd" == "antigravity" ]]; then
      version=$(DONT_PROMPT_WSL_INSTALL=1 "$cmd" --version 2>&1)
      codigo_salida=$?
    else
      version=$("$cmd" --version 2>&1)
      codigo_salida=$?
    fi
    version_resumida=$(printf '%s\n' "$version" | head -n 1)
    if [[ $codigo_salida -eq 0 ]]; then
      echo "  $cmd: OK (exit=${codigo_salida}; ${version_resumida:-sin version})"
    else
      echo "  $cmd: FAIL (exit=${codigo_salida}; ${version_resumida:-sin detalle})"
      ESTADO_VALIDACION=1
    fi
  else
    echo "  $cmd: FAIL (no encontrado)"
    ESTADO_VALIDACION=1
  fi
done
echo

echo "[6] Estado real de Antigravity"
if [[ -f "${HOME}/.cache/antigravity-status.env" ]]; then
  cat "${HOME}/.cache/antigravity-status.env"
else
  echo "Sin archivo de estado."
fi
echo

echo "[7] Estado real de VSCode"
if [[ -f "${HOME}/.cache/vscode-status.env" ]]; then
  cat "${HOME}/.cache/vscode-status.env"
else
  echo "Sin archivo de estado."
fi
echo

echo "[8] Estado real de Claude Code"
if [[ -f "${HOME}/.cache/claude-code-status.env" ]]; then
  cat "${HOME}/.cache/claude-code-status.env"
else
  echo "Sin archivo de estado."
fi
echo

echo "[9] Procesos reales de herramientas IA"
PID_ANTIGRAVITY=""
PID_VSCODE=""
PID_CLAUDE=""

for pid in /proc/[0-9]*; do
  [[ -r "${pid}/exe" ]] || continue
  exe="$(readlink -f "${pid}/exe" 2>/dev/null || true)"
  case "${exe}" in
    */antigravity|*/antigravity-bin|*/antigravity-ide|*/Antigravity\ IDE/antigravity-ide)
      PID_ANTIGRAVITY="${pid##*/}"
      printf "  Antigravity: PID=%s EXE=%s\n" "${PID_ANTIGRAVITY}" "${exe}"
      ;;
    */code)
      PID_VSCODE="${pid##*/}"
      printf "  VSCode: PID=%s EXE=%s\n" "${PID_VSCODE}" "${exe}"
      ;;
    */claude)
      PID_CLAUDE="${pid##*/}"
      printf "  Claude: PID=%s EXE=%s\n" "${PID_CLAUDE}" "${exe}"
      ;;
  esac
done

[[ -n "${PID_ANTIGRAVITY}" ]] || echo "  Antigravity IDE no esta ejecutandose."
[[ -n "${PID_VSCODE}" ]] || echo "  VSCode no esta ejecutandose."
[[ -n "${PID_CLAUDE}" ]] || echo "  Claude Code no esta ejecutandose."
echo

echo "[10] Sesion grafica"
echo "DISPLAY=${DISPLAY:-}"
xdpyinfo >/dev/null 2>&1 && echo "  X11=OK" || echo "  X11=FAIL"
pgrep -a Xvnc >/dev/null 2>&1 && echo "  Xvnc=OK" || echo "  Xvnc=FAIL"
pgrep -a websockify >/dev/null 2>&1 && echo "  noVNC=OK" || echo "  noVNC=FAIL"
pgrep -a xfce4-session >/dev/null 2>&1 && echo "  Xfce=OK" || echo "  Xfce=FAIL"
echo

echo "[11] D-Bus / Keyring"
cat "${HOME}/.cache/keyring-status.log" 2>/dev/null || true
pgrep -fa gnome-keyring-daemon || true
echo

echo "[12] Puertos"
ss -ltnp 2>/dev/null | grep -E '(:6080|:5901)' || true
echo

echo "[13] Variables de autostart"
echo "  ANTIGRAVITY_AUTOSTART=${ANTIGRAVITY_AUTOSTART:-false}"
echo "  ANTIGRAVITY_CONTINUE_IN_WSL=${ANTIGRAVITY_CONTINUE_IN_WSL:-true}"
echo "  VSCODE_AUTOSTART=${VSCODE_AUTOSTART:-false}"
echo "  CLAUDE_CODE_AUTOSTART=${CLAUDE_CODE_AUTOSTART:-false}"
echo

echo "[14] Ultimas lineas de logs"
for log in antigravity.log vscode.log claude-code.log xvnc.log novnc.log xfce.log; do
  if [[ -f "${HOME}/.cache/${log}" ]]; then
    echo "--- ${log} ---"
    tail -n 10 "${HOME}/.cache/${log}"
    echo
  fi
done

exit "$ESTADO_VALIDACION"
