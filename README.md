# AI Dev IDE en Podman - v1.0

Entorno QA de desarrollo sobre Debian 12 slim, XFCE y acceso gráfico mediante noVNC. El contenedor se llama `ai-dev-ide`, usa la imagen `localhost/ai-dev-ide:1.0` y monta `workspace/` en `/workspace`.
Los accesos directos de VS Code, Antigravity IDE, Firefox y Claude Code se instalan en el escritorio de XFCE y en el menú de  aplicaciones; ninguna de esas herramientas se abre automáticamente al iniciar la sesión.

## Requisitos

- Podman operativo en Windows o mediante `podman-machine-default`.
- Puerto local `6080` disponible.
- No se expone el puerto VNC `5901` al host.

## Flujo normal

Ejecutar desde esta carpeta:

```powershell
.\scripts\machine-v1.0.ps1 -Action Ensure
.\scripts\container-v1.0.ps1 -Action Up -Build
.\scripts\inspect-v1.0.ps1 -Action Status
.\scripts\validate-v1.0.ps1 -Action All
```

Abrir:

```text
http://127.0.0.1:6080/vnc.html
```

## Operación

```powershell
.\scripts\container-v1.0.ps1 -Action Start
.\scripts\container-v1.0.ps1 -Action Stop
.\scripts\container-v1.0.ps1 -Action Restart
.\scripts\container-v1.0.ps1 -Action Down
```

Reconstrucción sin caché:

```powershell
.\scripts\image-v1.0.ps1 -Action Build -NoCache
```

## Inspección y logs

```powershell
.\scripts\inspect-v1.0.ps1 -Action Status
.\scripts\inspect-v1.0.ps1 -Action Logs -Mode recent
.\scripts\inspect-v1.0.ps1 -Action Logs -Mode follow
.\scripts\inspect-v1.0.ps1 -Action Export
```

Los diagnósticos se guardan por defecto en `logs/logs-v1.0/` (resuelto respecto a la raíz del proyecto).

## Validación

```powershell
.\scripts\validate-v1.0.ps1 -Action All
.\scripts\validate-v1.0.ps1 -Action Workspace
.\scripts\validate-v1.0.ps1 -Action Connectivity -AllowFailures
```

## Limpieza

```powershell
.\scripts\container-v1.0.ps1 -Action Down -RemoveVolume
.\scripts\image-v1.0.ps1 -Action Remove -Force
```

## Herramientas incluidas

- Visual Studio Code.
- OpenAI Codex CLI.
- Antigravity IDE y CLI.
- Claude Code CLI.
- Claude Desktop Linux.

Antigravity SDK Python queda documentado como incompatible y no se instala en la imagen v1.0.

La autenticación se realiza durante runtime por cada usuario. No se almacenan credenciales en la imagen ni en el repositorio.

## Notas operativas y continuidad

- **Validación de parámetros en scripts PowerShell:** todos los scripts en `scripts/*.ps1` operan bajo `Set-StrictMode -Version Latest`; `-HostPort` acepta enteros en `1..65535` y `validate-v1.0.ps1 -Project` acepta solo nombres seguros (`[A-Za-z0-9._-]+`, sin `.` ni `..`).
- **Estándar de ingeniería:** los scripts PowerShell y Bash siguen el dominio rector `ingenieria-software` (`DEC-005` en `docs/DECISIONS.md`).
- **Estado de validación actual:** tras los ajustes de seguridad y fiabilidad (P0/P1/P2 del `2026-12-05`), están verificados estáticamente el formato LF/shebang de los scripts Bash, la sintaxis de los scripts PowerShell y pruebas negativas de parámetros; la revalidación runtime en Podman del host (`container-v1.0.ps1 -Action Up -Build -ForceRecreate`, `validate-v1.0.ps1 -Action All` e `inspect-v1.0.ps1 -Action Export`) permanece pendiente (`NO_VERIFICADO` desde sandbox).
- **Continuidad operativa:** el estado vigente, las decisiones aprobadas y los pasos para retomar se mantienen en `docs/CONTEXT.md`, `docs/DECISIONS.md` y `docs/HANDOFF.md`.
