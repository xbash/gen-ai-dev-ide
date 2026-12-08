# Decisiones del Proyecto — `gen-ai-dev-ide`

Registro de decisiones vigentes y aprobadas que condicionan el desarrollo y la operación del proyecto.

---

## DEC-001 — Arquitectura de contenedor y acceso gráfico loopback-only

- **Estado:** aprobada
- **Fecha:** 2026-08-21 (consolidada desde `docs/DECISIONES_TECNICAS.md`)
- **Aprobada por:** Dirección del proyecto (usuario)
- **Motivo:** Disponer de un entorno QA/desarrollo aislado y seguro sobre Podman sin exponer VNC nativo ni servicios a la LAN.
- **Alcance:** Base Debian 12 slim + XFCE/X11; acceso exclusivamente por HTTP + noVNC en `127.0.0.1:6080`; puerto VNC `5901` interno al contenedor; imagen `localhost/ai-dev-ide:1.0`; contenedor `ai-dev-ide`; volumen persistente `ai_dev_ide_home` en `/home/developer`; `./workspace` montado en `/workspace`.

## DEC-002 — Herramientas incluidas, autenticación en runtime y exclusión de SDK Python

- **Estado:** aprobada
- **Fecha:** 2026-08-21 (consolidada desde `docs/DECISIONES_TECNICAS.md`)
- **Aprobada por:** Dirección del proyecto (usuario)
- **Motivo:** Evitar credenciales en imagen/repositorio y documentar incompatibilidad upstream sin bloquear la entrega.
- **Alcance:** Se incluyen VS Code, Codex CLI, Antigravity IDE/CLI, Claude Code CLI y Claude Desktop Linux sin autostart al iniciar XFCE. Toda autenticación se realiza en runtime por usuario. Antigravity SDK Python queda excluido por incompatibilidad funcional upstream.

## DEC-003 — Interfaz pública consolidada en 5 scripts PowerShell v1.0

- **Estado:** aprobada
- **Fecha:** 2026-08-21 (consolidada desde `docs/DECISIONES_TECNICAS.md`)
- **Aprobada por:** Dirección del proyecto (usuario)
- **Motivo:** Reducir superficie operativa y mantener nombres canónicos portables en inglés relativos a `$PSScriptRoot`.
- **Alcance:** Entrypoints públicos únicos: `machine-v1.0.ps1`, `image-v1.0.ps1`, `container-v1.0.ps1`, `inspect-v1.0.ps1` y `validate-v1.0.ps1`, respaldados por `common-v1.0.ps1`. Los scripts Bash (`entrypoint.sh`, `scripts/*.sh`) quedan como comandos internos del runtime gráfico.

## DEC-004 — `gen-ai-dev-ide` como proyecto principal único

- **Estado:** aprobada
- **Fecha:** 2026-12-04
- **Aprobada por:** Dirección del proyecto (usuario)
- **Motivo:** `gen-ai-dev-ide` es la evolución más reciente de `ai-dev-ide-v1.0` (mismo `Containerfile`/`entrypoint.sh` más 9 archivos operativos actualizados) y evita mantener copias paralelas.
- **Alcance:** Todo desarrollo y operación continúa exclusivamente en `gen-ai-dev-ide`; el usuario archiva manualmente `ai-dev-ide-v0.6` y `ai-dev-ide-v1.0`.

## DEC-005 — Estándar de ingeniería obligatorio para todos los scripts

- **Estado:** aprobada
- **Fecha:** 2026-12-05
- **Aprobada por:** Dirección del proyecto (usuario)
- **Motivo:** Garantizar seguridad defensiva, manejo explícito de errores, validación de entradas y mantenibilidad uniforme en scripts operativos.
- **Alcance:** Todo script (`cmd`, PowerShell o Bash) del proyecto debe cumplir las mejores prácticas de la skill `/ingenieria-software` y del dominio `skills/ingenieria-software/README.md`. Se aprobó y ejecutó la adecuación incremental P0, P1 y P2 conservando compatibilidad de nombres y parámetros públicos v1.0 (sin exigir `-Force` adicional en `machine-v1.0.ps1 -Action Recreate`).
