#!/usr/bin/env bash
set -Eeuo pipefail

export HOME="${HOME:-/home/developer}"
export USER="${USER:-developer}"
export DISPLAY="${DISPLAY:-:1}"
export VNC_GEOMETRY="${VNC_GEOMETRY:-1600x900}"
export VNC_DEPTH="${VNC_DEPTH:-24}"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/tmp/runtime-${USER}}"
export BROWSER="${BROWSER:-/usr/bin/firefox-esr}"
export PATH="/home/developer/.local/bin:/usr/local/bin:${PATH}"

# Variables de control de autostart
export ANTIGRAVITY_AUTOSTART="${ANTIGRAVITY_AUTOSTART:-false}"
export ANTIGRAVITY_CONTINUE_IN_WSL="${ANTIGRAVITY_CONTINUE_IN_WSL:-true}"
export VSCODE_AUTOSTART="${VSCODE_AUTOSTART:-false}"
export CLAUDE_CODE_AUTOSTART="${CLAUDE_CODE_AUTOSTART:-false}"

VNC_PORT="${VNC_PORT:-5901}"
NOVNC_PORT="${NOVNC_PORT:-6080}"

mkdir -p \
  "${HOME}/Desktop" \
  "${HOME}/.cache" \
  "${HOME}/.config" \
  "${HOME}/.local/share/keyrings" \
  "${HOME}/.local/share/applications" \
  "${XDG_RUNTIME_DIR}" \
  /workspace

chmod 0700 "${XDG_RUNTIME_DIR}"

install_desktop_shortcuts() {
  local source_dir="/usr/share/applications"
  local desktop_dir="${HOME}/Desktop"
  local local_app_dir="${HOME}/.local/share/applications"
  local desktop_files=(
    antigravity-ide.desktop
    claude-code.desktop
    firefox.desktop
    terminal.desktop
    vscode.desktop
  )

  if [[ ! -d "${source_dir}" ]]; then
    echo "[entrypoint] WARN: no se encontro ${source_dir}; no se instalaron accesos directos."
    return 0
  fi

  mkdir -p "${desktop_dir}" "${local_app_dir}"

  for desktop_name in "${desktop_files[@]}"; do
    local desktop_file="${source_dir}/${desktop_name}"
    if [[ ! -f "${desktop_file}" ]]; then
      continue
    fi

    install -m 0755 "${desktop_file}" "${desktop_dir}/$(basename "${desktop_file}")"
    install -m 0644 "${desktop_file}" "${local_app_dir}/$(basename "${desktop_file}")"
  done
}

rm -f /tmp/.X1-lock /tmp/.X11-unix/X1

cleanup() {
  echo "[entrypoint] Cerrando servicios..."
  jobs -pr | xargs -r kill 2>/dev/null || true
}
trap cleanup TERM INT EXIT

echo "[entrypoint] v1.0 - entorno de desarrollo asistido por IA"
echo "[entrypoint] Componentes: VSCode, Antigravity IDE, Antigravity CLI, Claude Code, Claude CLI"
echo "[entrypoint] iniciando TigerVNC..."

Xvnc "${DISPLAY}" \
  -geometry "${VNC_GEOMETRY}" \
  -depth "${VNC_DEPTH}" \
  -rfbport "${VNC_PORT}" \
  -localhost yes \
  -SecurityTypes None \
  -AlwaysShared=1 \
  -AcceptKeyEvents=1 \
  -AcceptPointerEvents=1 \
  >"${HOME}/.cache/xvnc.log" 2>&1 &
PID_VNC=$!

for _ in $(seq 1 30); do
  xdpyinfo -display "${DISPLAY}" >/dev/null 2>&1 && break
  sleep 0.5
done

if ! xdpyinfo -display "${DISPLAY}" >/dev/null 2>&1; then
  echo "[entrypoint] ERROR: X/VNC no quedo disponible."
  cat "${HOME}/.cache/xvnc.log" || true
  exit 1
fi

install_desktop_shortcuts

echo "[entrypoint] iniciando noVNC..."
websockify \
  --web=/usr/share/novnc \
  "0.0.0.0:${NOVNC_PORT}" \
  "127.0.0.1:${VNC_PORT}" \
  >"${HOME}/.cache/novnc.log" 2>&1 &
PID_NOVNC=$!

echo "[entrypoint] iniciando sesion grafica (XFCE)..."
dbus-run-session -- bash -lc '
  set -Eeuo pipefail

  export PATH="/home/developer/.local/bin:/usr/local/bin:${PATH}"

  eval "$(gnome-keyring-daemon --start --components=secrets 2>/dev/null || true)"

  {
    echo "DBUS_SESSION_BUS_ADDRESS=${DBUS_SESSION_BUS_ADDRESS:+present}"
    echo "GNOME_KEYRING_CONTROL=${GNOME_KEYRING_CONTROL:+present}"
  } > "${HOME}/.cache/keyring-status.log"

  xfce4-session >"${HOME}/.cache/xfce.log" 2>&1 &
  PID_XFCE=$!

  sleep 3

  wait "${PID_XFCE}"
' &
PID_DESKTOP=$!

echo "[entrypoint] noVNC disponible: http://127.0.0.1:${NOVNC_PORT}/vnc.html"
echo "[entrypoint] Componentes disponibles:"
echo "  - Antigravity IDE: escritorio o menu XFCE > Desarrollo > Antigravity IDE"
echo "  - VSCode:          escritorio o menu XFCE > Desarrollo > VSCode"
echo "  - Claude Code:     escritorio o menu XFCE > Desarrollo > Claude Code"
echo "  - Terminal:        menu XFCE > Terminal"

wait -n "${PID_VNC}" "${PID_NOVNC}" "${PID_DESKTOP}"
EXIT_CODE=$?
echo "[entrypoint] Un proceso principal termino (exit_code=${EXIT_CODE})."
exit "${EXIT_CODE}"
