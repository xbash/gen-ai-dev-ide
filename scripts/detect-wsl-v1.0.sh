#!/usr/bin/env bash
set -u

# v1.0 - detecta si el contenedor corre bajo WSL
# Exit 0  : no WSL
# Exit 10 : WSL detectado

if [[ -f /proc/sys/kernel/osrelease ]]; then
  OSRELEASE="$(cat /proc/sys/kernel/osrelease 2>/dev/null || true)"
else
  OSRELEASE="$(uname -r 2>/dev/null || true)"
fi

if echo "${OSRELEASE}" | grep -qiE 'microsoft|wsl'; then
  echo "WSL"
  exit 10
fi

if [[ -f /proc/version ]] && grep -qiE 'microsoft|wsl' /proc/version 2>/dev/null; then
  echo "WSL"
  exit 10
fi

if mount | grep -qiE 'C:\\|/mnt/c' 2>/dev/null; then
  echo "WSL"
  exit 10
fi

echo "NO_WSL"
exit 0
