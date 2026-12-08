# CHANGELOG

## v1.0 — Endurecimiento operativo y continuidad (2026-12-05, sin revalidación runtime en host)

- Se alineó `compose.yml` con `container_name: ai-dev-ide` y `desktop-entries/vscode.desktop` con `start-vscode-v1.0`.
- Se corrigieron `scripts/validate-environment-v1.0.sh` (`DONT_PROMPT_WSL_INSTALL=1` para `antigravity --version`) y `scripts/start-vscode-v1.0.sh` (detección de procesos reales `*/code` vía `/proc`).
- Se aplicó endurecimiento P0/P1/P2 en `entrypoint.sh`, `scripts/*.sh` y `scripts/*.ps1` (`Set-StrictMode -Version Latest`, `[CmdletBinding()]`, validación de rangos y `-Project`, temporales con `mktemp -d` + `trap`, verificación de `$LASTEXITCODE`, salida de `inspect-v1.0.ps1` relativa al proyecto y código de salida en `Status`).
- Se consolidó la continuidad operativa en `docs/CONTEXT.md`, `docs/DECISIONS.md` y `docs/HANDOFF.md`.
- Validación verificada: formato LF/shebang Bash (7/7), parser PowerShell (6/6) y pruebas negativas de parámetros (12/12); revalidación runtime en Podman del host pendiente (`NO_VERIFICADO`).

## v1.0

- Se consolidó el ambiente QA sobre Debian 12 slim, XFCE y noVNC.
- Se estandarizaron la imagen `localhost/ai-dev-ide:1.0` y el contenedor
  `ai-dev-ide`.
- Se incorporaron VS Code, Codex CLI, Antigravity IDE/CLI, Claude Code CLI y
  Claude Desktop Linux.
- Se retiró el Antigravity SDK Python por incompatibilidad funcional upstream.
- Se consolidó la operación en cinco scripts PowerShell:
  `machine-v1.0.ps1`, `image-v1.0.ps1`, `container-v1.0.ps1`,
  `inspect-v1.0.ps1` y `validate-v1.0.ps1`.
- Se validaron noVNC, `/workspace`, conectividad QA y el flujo runtime completo.
- Se generaron diagnósticos en `logs/`.

## Versiones anteriores

Las versiones anteriores se conservan únicamente como releases históricos
independientes y no forman parte del flujo operativo v1.0.
