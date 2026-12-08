# Handoff Operativo — `gen-ai-dev-ide`

- **Fecha de corte:** 2026-12-08
- **Raíz del proyecto:** `.` (`gen-ai-dev-ide`)
- **Estado de Git al cierre:** Repositorio Git inicializado en rama `main` (tag `v1.0`, remoto `https://github.com/xbash/gen-ai-dev-ide.git`).

## 1. Estado verificable al cierre

- **Último hito alcanzado:** Se completaron y verificaron estáticamente las correcciones técnicas y el hardening **P0 + P1 + P2** en los 7 scripts Bash (`entrypoint.sh`, `scripts/*.sh`), los 6 scripts PowerShell (`scripts/*.ps1`) y `compose.yml`; quedaron alineados `README.md` y `CHANGELOG.md`; el usuario archivó `ai-dev-ide-v0.6` y `ai-dev-ide-v1.0` (`DEC-004`); y se aplicó el precheck público (`.gitignore` + sanitización de rutas locales) para inicializar Git y publicar la release `v1.0` en GitHub.
- **Evidencia comprobada (2026-12-05):**
  - 7/7 scripts Bash con `BOM=False`, `CR=False` (LF puro) y `ShebangOK=True`.
  - 6/6 scripts PowerShell con `PS1_ERRORS=0` y carga limpia de `scripts/common-v1.0.ps1` bajo `Set-StrictMode -Version Latest`.
  - 12/12 pruebas negativas de parámetros (`-Project`, `-HostPort`, `-Timeout`, `-TailLines`, `-MemoryMb`, `-Cpus`, `-Image`) rechazadas antes de invocar Podman.
- **Puerta de entrega actual:** `CONDICIONADO` — falta ejecutar el rebuild y la validación runtime en una shell PowerShell del host con acceso a Podman (`NO_VERIFICADO` desde el sandbox del agente).

## 2. Ruta de lectura mínima para retomar

1. `docs/DECISIONS.md` — acuerdos vigentes (`DEC-001` a `DEC-005`).
2. `docs/HANDOFF.md` — este documento (estado, pendientes y siguiente paso).
3. `docs/CONTEXT.md` — arquitectura, inventario de scripts, evidencia y restricciones.
4. `README.md` — flujo operativo de comandos v1.0.

## 3. Próximas acciones priorizadas

1. **[P0 — Ejecución en host] Reconstruir imagen y validar runtime completo tras P0/P1/P2:**
   ```powershell
   # Ejecutar desde la raíz del proyecto gen-ai-dev-ide
   .\scripts\machine-v1.0.ps1 -Action Ensure
   .\scripts\container-v1.0.ps1 -Action Up -Build -ForceRecreate
   .\scripts\inspect-v1.0.ps1 -Action Status
   .\scripts\validate-v1.0.ps1 -Action All
   podman exec ai-dev-ide start-vscode-v1.0
   .\scripts\inspect-v1.0.ps1 -Action Export
   Get-Content .\logs\logs-v1.0\diagnostics-status.txt
   ```
   - **Dependencia:** Ejecutar en PowerShell del host con acceso a Podman (`podman-machine-default`).
   - **Criterio de cierre:** `logs/logs-v1.0/diagnostics-status.txt` muestra 5/5 `OK` (incluyendo `validate-environment.txt`), `podman-logs.txt` sin `NativeCommandError` espurios, y `~/.cache/vscode-status.env` registra `VSCODE_STARTED=1`.
2. **[P1 — Verificación funcional en noVNC] Validar apertura de herramientas y `bash -n` dentro del contenedor:**
   - Abrir `http://127.0.0.1:6080/vnc.html` y verificar arranque de VS Code, Antigravity IDE y Claude Code desde los lanzadores de escritorio/menú.
   - Opcionalmente ejecutar dentro del contenedor `bash -n /usr/local/bin/*-v1.0` para confirmar sintaxis Bash en runtime.
   - **Criterio de cierre:** las herramientas abren en XFCE sin errores de entorno y sus archivos `*-status.env` reflejan estado real.
3. **[P2 — Gobernanza documental] Resolver rectores pendientes de decisión:**
   - Definir destino de `CLAUDE.md` / `AGENTS.md` (`ALR-03`) y de los documentos previos en `docs/` (`CONTEXTO_PROYECTO.md`, `DECISIONES_TECNICAS.md`, `PENDIENTES.md`, `REGISTRO_CAMBIOS.md`, `BITACORA_*.md`) + `leeme.txt` (`ALR-04`), y aplicar tras aprobación (`README.md` y `CHANGELOG.md` ya quedaron alineados).
   - **Criterio de cierre:** sin documentos contradictorios ni referencias rotas (`@AGENTS.md`).

## 4. Riesgos, bloqueos y qué falta verificar

- **Bloqueo de entorno de agente:** `podman` falla en sandbox con `Access is denied` sobre `storage.conf` y `bash.exe` falla con `Bash/E_ACCESSDENIED`. Las pruebas runtime solo son verificables en el host del usuario.
- **NO_VERIFICADO tras cambios del 2026-12-05:** comportamiento en vivo del contenedor recreado con el nuevo `entrypoint.sh`, `validate-environment-v1.0.sh`, `start-vscode-v1.0.sh`, `start-claude-code-v1.0.sh`, `validate-connectivity-v1.0.sh` y los scripts PowerShell bajo `Set-StrictMode -Version Latest` (incluida la ruta de fallback WSL).
- **Discrepancias documentales abiertas:**
  - `CLAUDE.md` contiene `@AGENTS.md`, pero `AGENTS.md` no existe en la raíz.
  - Los archivos previos en `docs/` (`CONTEXTO_PROYECTO.md`, `DECISIONES_TECNICAS.md`, `PENDIENTES.md`, `REGISTRO_CAMBIOS.md`, `BITACORA_*.md`, fechados `2026-08-21`) coexisten con los artefactos estándar recién creados; `CONTEXTO_PROYECTO.md` aún contiene referencias obsoletas (`antigravity-ide:0.6`, `antigravity_ide_home`).
  - `logs/logs-v1.0/` aún contiene los diagnósticos anteriores (`2026-10-05`, con `FAIL validate-environment.txt`) hasta correr la acción 1.

## 5. Pendientes de decisión (dirección del proyecto)

- **Precheck público y repositorio Git:** `.gitignore` agregado (excluye `logs/`, `prompts/`, `leeme.txt`, `.env*`, temporales) y rutas locales sanitizadas en `docs/` antes de publicar en GitHub (`xbash/gen-ai-dev-ide`). Queda pendiente evaluar `LICENSE` si se requiere licencia explícita.
- **Instrucciones de agente (`AGENTS.md` / `CLAUDE.md`):** decidir si se crea `AGENTS.md` en la raíz (referenciando `/ingenieria-software` y las reglas locales) o si se actualiza/retira `CLAUDE.md`.
- **Documentos previos en `docs/` y `leeme.txt`:** decidir si se archivan/eliminan los archivos del esquema anterior (`CONTEXTO_PROYECTO.md`, `DECISIONES_TECNICAS.md`, `PENDIENTES.md`, `REGISTRO_CAMBIOS.md`, `BITACORA_*.md`, `leeme.txt`) una vez confirmada la continuidad en `CONTEXT.md`, `DECISIONS.md` y `HANDOFF.md`.
- **Guardia destructiva en `machine-v1.0.ps1`:** confirmar si `Recreate` se mantiene sin `-Force` o si se exigirá `-Force` en una versión posterior.
