#!/usr/bin/env bash
set -uo pipefail

TMP_DIR="$(mktemp -d)"
cleanup() {
  rm -rf "${TMP_DIR}"
}
trap cleanup EXIT

echo "=== Matriz conectividad QA / AI Dev IDE Podman v1.0 ==="
echo

ESTADO=0

imprimir_resultado() {
  local categoria="$1"
  local destino="$2"
  local resultado="$3"
  local detalle="$4"
  printf '%-8s | %-50s | %-6s | %s\n' "${categoria}" "${destino}" "${resultado}" "${detalle}"
}

probar_dns() {
  local destino="$1"
  if getent hosts "${destino}" >"${TMP_DIR}/qa-dns.out" 2>"${TMP_DIR}/qa-dns.err"; then
    imprimir_resultado "DNS" "${destino}" "OK" "$(head -n 1 "${TMP_DIR}/qa-dns.out")"
  else
    ESTADO=1
    imprimir_resultado "DNS" "${destino}" "FAIL" "$(tr '\n' ' ' <"${TMP_DIR}/qa-dns.err")"
  fi
}

probar_http() {
  local destino="$1"
  local codigo
  local codigo_curl
  codigo="$(curl -L -sS -o /dev/null -w '%{http_code}' --connect-timeout 8 --max-time 20 "${destino}" 2>"${TMP_DIR}/qa-http.err")"
  codigo_curl=$?
  if [[ ${codigo_curl} -eq 0 && "${codigo}" =~ ^[1-5][0-9][0-9]$ ]]; then
    imprimir_resultado "HTTP" "${destino}" "OK" "status=${codigo}"
  else
    ESTADO=1
    imprimir_resultado "HTTP" "${destino}" "FAIL" "status=${codigo:-none} $(tr '\n' ' ' <"${TMP_DIR}/qa-http.err")"
  fi
}

probar_tcp() {
  local destino="$1"
  local host="${destino%:*}"
  local puerto="${destino##*:}"
  if [[ -z "${host}" || -z "${puerto}" || "${host}" == "${puerto}" ]]; then
    ESTADO=1
    imprimir_resultado "TCP" "${destino}" "FAIL" "formato esperado host:puerto"
    return
  fi
  if nc -z -w 8 "${host}" "${puerto}" >"${TMP_DIR}/qa-tcp.out" 2>"${TMP_DIR}/qa-tcp.err"; then
    imprimir_resultado "TCP" "${destino}" "OK" "connect"
  else
    ESTADO=1
    imprimir_resultado "TCP" "${destino}" "FAIL" "$(tr '\n' ' ' <"${TMP_DIR}/qa-tcp.err")"
  fi
}

probar_ssh() {
  local destino="$1"
  local host="${destino%:*}"
  local puerto="${destino##*:}"
  if [[ -z "${host}" || -z "${puerto}" || "${host}" == "${puerto}" ]]; then
    ESTADO=1
    imprimir_resultado "SSH" "${destino}" "FAIL" "formato esperado host:puerto"
    return
  fi
  if ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new -o ConnectTimeout=8 -p "${puerto}" "${host}" exit >"${TMP_DIR}/qa-ssh.out" 2>"${TMP_DIR}/qa-ssh.err"; then
    imprimir_resultado "SSH" "${destino}" "OK" "autenticacion no interactiva OK"
  else
    codigo_salida=$?
    if grep -qiE 'permission denied|authenticat' "${TMP_DIR}/qa-ssh.err"; then
      imprimir_resultado "SSH" "${destino}" "OK" "puerto responde; autenticacion no validada"
    else
      ESTADO=1
      imprimir_resultado "SSH" "${destino}" "FAIL" "exit=${codigo_salida} $(tr '\n' ' ' <"${TMP_DIR}/qa-ssh.err")"
    fi
  fi
}

echo "Categoria | Destino                                             | Estado | Detalle"
echo "----------|-----------------------------------------------------|--------|--------"

# Targets por defecto si no se pasan variables de entorno
DEFAULT_DNS="${QA_DNS_TARGETS:-github.com anthropic.com api.anthropic.com registry.npmjs.org}"
DEFAULT_HTTP="${QA_HTTP_URLS:-https://github.com https://api.anthropic.com https://registry.npmjs.org}"
DEFAULT_TCP="${QA_TCP_TARGETS:-github.com:443 anthropic.com:443 api.anthropic.com:443}"

read -r -a DNS_TARGETS <<< "${DEFAULT_DNS}"
for elemento in "${DNS_TARGETS[@]}"; do
  [[ -n "${elemento}" ]] && probar_dns "${elemento}"
done

read -r -a HTTP_TARGETS <<< "${DEFAULT_HTTP}"
for elemento in "${HTTP_TARGETS[@]}"; do
  [[ -n "${elemento}" ]] && probar_http "${elemento}"
done

read -r -a TCP_TARGETS <<< "${DEFAULT_TCP}"
for elemento in "${TCP_TARGETS[@]}"; do
  [[ -n "${elemento}" ]] && probar_tcp "${elemento}"
done

if [[ -n "${QA_SSH_TARGETS:-}" ]]; then
  read -r -a SSH_TARGETS <<< "${QA_SSH_TARGETS}"
  for elemento in "${SSH_TARGETS[@]}"; do
    [[ -n "${elemento}" ]] && probar_ssh "${elemento}"
  done
fi

exit "${ESTADO}"
