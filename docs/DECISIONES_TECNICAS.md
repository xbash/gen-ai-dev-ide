# Decisiones técnicas v1.0

## Arquitectura

- Debian 12 slim con XFCE/X11.
- Acceso gráfico únicamente por HTTP + noVNC en `127.0.0.1:6080`.
- El puerto VNC `5901` permanece interno al contenedor.
- `workspace/` se monta en `/workspace`.
- Imagen: `localhost/ai-dev-ide:1.0`.
- Contenedor: `ai-dev-ide`.

## Herramientas

- VS Code, Codex CLI, Antigravity IDE/CLI, Claude Code CLI y Claude Desktop.
- La autenticación se realiza en runtime y no se incorpora al build.
- Antigravity SDK Python queda incompatible por ausencia de los módulos Python
  generados requeridos por el paquete upstream.

## Operación

La interfaz pública se reduce a `machine-v1.0.ps1`, `image-v1.0.ps1`,
`container-v1.0.ps1`, `inspect-v1.0.ps1` y `validate-v1.0.ps1`.
`common-v1.0.ps1` es la biblioteca interna compartida.

Los scripts Bash restantes se copian dentro de la imagen y son comandos
internos del runtime gráfico.
Los lanzadores `.desktop` de las herramientas se instalan en el escritorio de
XFCE y en el menú de aplicaciones; no hay autostart de IDE, VS Code ni Claude
Code al iniciar la sesión.

## Evidencia

El runtime v1.0 fue validado con usuario `developer`, noVNC HTTP 200,
`/workspace/qa-smoke`, conectividad QA y diagnóstico exportado en `logs/`.
