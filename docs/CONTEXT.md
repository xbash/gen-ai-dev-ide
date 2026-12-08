# Contexto del Proyecto — `gen-ai-dev-ide`

- **Fecha de corte:** 2026-12-08
- **Raíz del proyecto:** `.` (`gen-ai-dev-ide`)
- **Estado de Git:** Repositorio Git inicializado en rama `main` (tag `v1.0`, remoto `https://github.com/xbash/gen-ai-dev-ide.git`).
- **Versión operativa:** `v1.0` (`ai-dev-ide-v0.6` y `ai-dev-ide-v1.0` ya archivados fuera del proyecto por el usuario).

## 1. Objetivo y alcance

Entorno QA/desarrollo aislado sobre **Podman** con Debian 12 slim, escritorio **XFCE/X11** y acceso gráfico exclusivo por **noVNC** en loopback (`http://127.0.0.1:6080/vnc.html`), evitando exponer el puerto VNC nativo (`5901`) al host.

- **Imagen:** `localhost/ai-dev-ide:1.0`
- **Contenedor:** `ai-dev-ide`
- **Volumen persistente:** `ai_dev_ide_home` montado en `/home/developer`
- **Workspace compartido:** `./workspace` montado en `/workspace` (`rw`)
- **Herramientas instaladas en la imagen (`Containerfile`):** Visual Studio Code, OpenAI Codex CLI, Antigravity IDE y CLI (`agy`), Claude Code CLI, Claude Desktop Linux y Firefox ESR. Los accesos directos `.desktop` se instalan en `~/Desktop` y `~/.local/share/applications` sin autostart al iniciar sesión.
- **Fuera de alcance:** Antigravity SDK Python (marcado incompatible upstream).

## 2. Estructura relevante

```text
gen-ai-dev-ide/
├── .gitignore                       # Excluye logs/, prompts/, leeme.txt, .env* y artefactos locales
├── Containerfile
├── compose.yml
├── entrypoint.sh
├── README.md
├── CHANGELOG.md
├── CLAUDE.md                        # Apunta a @AGENTS.md (archivo inexistente)
├── desktop-entries/                 # 5 lanzadores .desktop (VS Code, Antigravity, Claude Code, Firefox, Terminal)
├── docs/                            # Continuidad vigente (CONTEXT.md, DECISIONS.md, HANDOFF.md) + documentos previos v1.0
├── logs/logs-v1.0/                  # Últimos diagnósticos exportados (2026-10-05)
├── prompts/                         # Prompt de inspección (como-vamos.md)
├── scripts/                         # 6 scripts PowerShell (.ps1) y 6 scripts Bash (.sh)
└── workspace/qa-smoke/              # Prueba de humo (hello.py, run-smoke.sh)
```

- **Interfaz operativa pública (PowerShell):** `scripts/machine-v1.0.ps1`, `scripts/image-v1.0.ps1`, `scripts/container-v1.0.ps1`, `scripts/inspect-v1.0.ps1`, `scripts/validate-v1.0.ps1` (con biblioteca compartida `scripts/common-v1.0.ps1`).
- **Scripts internos de runtime (Bash):** `entrypoint.sh`, `scripts/detect-wsl-v1.0.sh`, `scripts/start-antigravity-v1.0.sh`, `scripts/start-claude-code-v1.0.sh`, `scripts/start-vscode-v1.0.sh`, `scripts/validate-connectivity-v1.0.sh`, `scripts/validate-environment-v1.0.sh`.

## 3. Estado técnico actual y evidencia

### Verificado estáticamente tras cambios del 2026-12-05 (P0 + P1 + P2)

- **Scripts Bash (7 archivos: `entrypoint.sh` + `scripts/*.sh`):**
  - Formato verificado byte a byte: `BOM=False`, `CR=False` (LF puro) y `ShebangOK=True`.
  - Correcciones aplicadas:
    - `scripts/validate-environment-v1.0.sh`: incluye `DONT_PROMPT_WSL_INSTALL=1` en la verificación de `antigravity --version` además de `code`.
    - `scripts/start-vscode-v1.0.sh`: detecta procesos reales `*/code` vía `/proc/[0-9]*/exe` (igual que `start-antigravity-v1.0.sh`) tras el fork de Electron.
    - `entrypoint.sh`: elimina interpolación externa de variables dentro del bloque `dbus-run-session -- bash -lc '...'`.
    - `scripts/validate-connectivity-v1.0.sh`: agrega `set -uo pipefail`, temporales en `mktemp -d` con `trap cleanup EXIT` y lectura de targets con `read -r -a`.
    - `scripts/start-antigravity-v1.0.sh`: elimina temporal huérfano `/tmp/antigravity-wsl-check.txt`.
    - `scripts/start-claude-code-v1.0.sh`: valida `xfce4-terminal` y agrega detección de respaldo `buscar_pids_terminal`.
- **Scripts PowerShell (6 archivos: `scripts/*.ps1`):**
  - Parser de PowerShell verificado: `PS1_ERRORS=0`.
  - Carga de `scripts/common-v1.0.ps1` bajo `Set-StrictMode -Version Latest`: OK (`$DefaultConfig` con 15 claves).
  - Hardening aplicado: `[CmdletBinding()]`, `Set-StrictMode -Version Latest`, validación de rangos y cadenas no vacías (`HostPort`, `Timeout`, `TailLines`, `MemoryMb`, `DiskSizeGb`, `Cpus`, `Project`, etc.), paso posicional seguro en `validate-v1.0.ps1`, limpieza de `ErrorRecord` en `Invoke-PodmanOutput`, propagación de códigos de salida y validación de `$LASTEXITCODE` en `container-v1.0.ps1`, `inspect-v1.0.ps1` y `machine-v1.0.ps1`, y `--cgroup-manager=cgroupfs` en `Invoke-PodmanFromProjectRoot` (modo `wsl`).
  - Pruebas negativas de parámetros verificadas (12/12 rechazados antes de invocar Podman): `-Project` (`'../etc'`, `'..'`, `'.'`, `'a; id'`, `'foo bar'`), `-HostPort` (`99999`, `0`), `-Timeout` (`1`), `-TailLines` (`0`), `-MemoryMb` (`100`), `-Cpus` (`999`), `-Image` (`''`).
- **Composición:** `compose.yml` alineado con `container_name: ai-dev-ide`.
- **Rectores alineados (2026-12-05):** `README.md` y `CHANGELOG.md` actualizados con validaciones de parámetros, `DEC-005`, ubicación `logs/logs-v1.0/` y estado de validación (`NO_VERIFICADO` en host).

### Último runtime observado en disco (previo a los cambios del 2026-12-05)

- Diagnósticos en `logs/logs-v1.0/` (`2026-10-05 23:55`): `podman-ps.txt`, `podman-inspect.txt`, `podman-logs.txt` y `validate-connectivity.txt` en `OK`; `validate-environment.txt` falló con `exit=1` por el chequeo de `antigravity --version` en WSL2 (causa ya corregida en el código actual).
- **NO_VERIFICADO tras los cambios del 2026-12-05:** rebuild de imagen `localhost/ai-dev-ide:1.0`, arranque del contenedor `ai-dev-ide`, ejecución de `bash -n` dentro del contenedor, `validate-v1.0.ps1 -Action All` y exportación limpia en `logs/logs-v1.0/`.

## 4. Límites y restricciones permanentes

- **Entorno Podman/WSL:** las sesiones de agente en sandbox reciben `Access is denied` sobre `%APPDATA%\containers\storage.conf` y `Bash/E_ACCESSDENIED` en `bash.exe` (WSL); toda validación runtime de Podman debe ejecutarse desde una shell PowerShell del host con acceso a Podman.
- **Formato de scripts Linux:** `entrypoint.sh` y `scripts/*.sh` deben mantenerse siempre en UTF-8 sin BOM y fin de línea LF (`\n`).
- **Seguridad y red:** no almacenar credenciales ni secretos en la imagen ni en el repositorio (autenticación solo en runtime por usuario); no exponer puerto `5901` ni enlaces fuera de `127.0.0.1:6080`.
- **Portabilidad:** los scripts PowerShell deben resolver rutas desde `$PSScriptRoot` (no desde rutas fijas ni `Get-Location`).
- **Estándar de scripts:** todos los scripts (`cmd`, PowerShell o Bash) deben seguir las reglas del dominio `skills/ingenieria-software/README.md`.
