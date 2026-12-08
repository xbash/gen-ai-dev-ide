# Contexto del Proyecto

## Estado al 2026-08-20

Proyecto: PoC de Antigravity IDE Linux en contenedor Podman con GUI via noVNC.

Objetivo vigente: disponer de un ambiente QA aislado en Podman para ejecutar
Antigravity IDE en una laptop corporativa donde algunos binarios locales de
Antigravity son bloqueados por antivirus.

Ruta corporativa esperada:

```text
<ruta-corporativa>\agy-ide-podman
```

Nota de portabilidad: los scripts v1.0 no deben asumir una unidad o ruta fija;
deben derivar la ruta desde `$PSScriptRoot` y convertirla a WSL con `wslpath`.

Actualizacion de continuidad: la linea activa de scripts v1.0 usa nombres
operativos en ingles (`validate-v1.0.ps1`, `inspect-v1.0.ps1`,
`machine-v1.0.ps1`, `container-v1.0.ps1`, etc.). No reintroducir nombres
en español como `validar-todo`, `estado`, `construir` o `iniciar`.

## Arquitectura Validada

- Host Windows con Podman Machine sobre WSL2.
- Distro WSL: `podman-machine-default`.
- Imagen: `localhost/antigravity-ide:0.6`.
- Contenedor: `antigravity-ide`.
- Acceso GUI: `http://127.0.0.1:6080/vnc.html`.
- Workspace montado: `workspace\` del proyecto hacia `/workspace`.
- Home persistente: volumen `antigravity_ide_home` hacia `/home/developer`.

## Estado Operativo Verificado

- La VM puede recrearse desde cero con `scripts\machine-v1.0.ps1`.
- La imagen `localhost/antigravity-ide:0.6` se reconstruyo correctamente.
- El contenedor `antigravity-ide` se creo y arranco correctamente.
- noVNC respondio y los accesos fueron probados.
- El agente dentro del IDE fue probado.
- La persistencia de `antigravity_ide_home` y `workspace\` fue confirmada tras
  reiniciar el contenedor.

## Version Actual

Version del proyecto: `v1.0`.

La version v1.0:

- usa scripts PowerShell relativos al directorio del proyecto;
- convierte la ruta Windows actual a ruta WSL con `wslpath`;
- invoca `podman` directamente via `wsl.exe --distribution ... --exec podman`;
- evita dejar al usuario en una shell WSL interactiva;
- usa `ANTIGRAVITY_CONTINUE_IN_WSL=true` para definir
  `DONT_PROMPT_WSL_INSTALL=1` cuando WSL fue detectado.
- instala Antigravity IDE desde el tarball oficial Linux x64 resuelto desde
  `https://antigravity.google/download?platform=linux`;
- mantiene una sola linea operativa de scripts v1.0 en `scripts\`;
- agrega matriz de conectividad QA para DNS, HTTP, TCP y SSH.

## Evidencia Local

Evidencia generada durante la sesion:

```text
diagnostico-v03-host-bloqueado\
diagnostico-v03-host-real\
diagnostico-v04-validado\
```

Artefacto release generado:

```text
..\release\antigravity-ide-podman-v1.0.zip
```

Estado actual del release limpio:

- El zip local fue regenerado el `2026-08-20 01:31`.
- La falta de acceso a la unidad corporativa se observo solo en esta sesion de Codex sobre el
  laptop personal del usuario.
- En el laptop corporativo del usuario dicha unidad si esta montada; por lo
  tanto, la publicacion del release limpio en esa ruta queda considerada
  operativamente viable.

Respaldo historico conservado:

```text
..\release\antigravity-ide-podman-v0.4.zip
```

## Limitaciones

- El cliente Podman de Windows puede no conectar al socket SSH configurado.
- La ruta validada usa Podman dentro de `podman-machine-default`.
- La reconstruccion total desde cero depende de volver a crear o arrancar
  `podman-machine-default` antes del build.
- El healthcheck nativo de Podman no se usa porque en esta WSL falla al
  intentar registrar timers mediante systemd.
- La validacion funcional del IDE y de noVNC ya fue confirmada en la shell del
  host; el backend operativo por defecto quedo confirmado como `podman` remoto
  Windows.
- La medicion puntual de recursos en host para `antigravity-ide` observo un
  rango estable de CPU cercano a `3.35%-3.98%` y memoria cercana a
  `252MB / 25.2GB` (`1.00%`) con el IDE activo.
- La matriz de conectividad QA valida alcance de red desde el contenedor; no
  prueba comportamiento nativo Windows ni autenticacion completa WinRM.
- Tras normalizar `entrypoint.sh` y scripts Bash a UTF-8 sin BOM/LF, se debe
  ejecutar un rebuild forzado antes de validar runtime para descartar imagenes
  antiguas con shebang corrupto.



