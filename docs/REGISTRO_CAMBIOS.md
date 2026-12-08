# Registro de cambios v1.0

## v1.0

- Ambiente Debian 12 slim, XFCE y noVNC loopback-only.
- VS Code, Codex CLI, Antigravity IDE/CLI, Claude Code CLI y Claude Desktop.
- Antigravity SDK Python retirado y documentado como incompatible.
- Imagen `localhost/ai-dev-ide:1.0` y contenedor `ai-dev-ide`.
- Scripts PowerShell consolidados en cinco entrypoints y `common-v1.0.ps1`.
- Scripts Bash internos conservados para el runtime gráfico y sus validaciones.
- Runtime completo validado y diagnósticos generados en `logs/`.

## Seguridad operativa

- No se publican credenciales en la imagen ni en el repositorio.
- No se agrega exposición LAN ni VNC nativo.
- La eliminación de volumen e imagen requiere parámetros explícitos.
