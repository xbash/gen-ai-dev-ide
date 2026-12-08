FROM docker.io/library/debian:12-slim

LABEL org.opencontainers.image.title="QA Development Environment" \
      org.opencontainers.image.description="Debian slim with XFCE and browser-only noVNC access" \
      org.opencontainers.image.version="1.0"

ARG DEBIAN_FRONTEND=noninteractive
ARG DEV_UID=1000
ARG DEV_GID=1000
ARG NODE_VERSION=20

ENV TZ=America/Santiago \
    LANG=es_CL.UTF-8 \
    LC_ALL=es_CL.UTF-8 \
    DISPLAY=:1 \
    VNC_GEOMETRY=1600x900 \
    VNC_DEPTH=24 \
    BROWSER=/usr/bin/firefox-esr \
    ANTIGRAVITY_AUTOSTART=false \
    ANTIGRAVITY_CONTINUE_IN_WSL=true \
    VSCODE_AUTOSTART=false \
    CLAUDE_CODE_AUTOSTART=false \
    PATH="/usr/local/bin:/usr/local/sbin:/usr/bin:/usr/sbin:/bin:/sbin:/home/developer/.local/bin"

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        gnupg \
        locales \
        tzdata \
        tini \
        xfce4 \
        xfce4-terminal \
        dbus-x11 \
        dbus-user-session \
        gnome-keyring \
        libsecret-1-0 \
        libsecret-tools \
        libgbm1 \
        libwayland-server0 \
        tigervnc-standalone-server \
        tigervnc-common \
        novnc \
        websockify \
        firefox-esr \
        firefox-esr-l10n-es-cl \
        git \
        openssh-client \
        netcat-openbsd \
        iputils-ping \
        xdg-utils \
        x11-utils \
        procps \
        iproute2 \
        less \
        nano \
        file \
        python3-pip \
        wget \
        software-properties-common \
        apt-transport-https \
        libxshmfence1 \
        libnss3 \
        libatk-bridge2.0-0 \
        libgtk-3-0 \
        libdrm2 \
    && sed -i 's/^# *\(es_CL.UTF-8 UTF-8\)/\1/' /etc/locale.gen \
    && locale-gen \
    && rm -rf /var/lib/apt/lists/*

# CLAUDE DESKTOP PARA LINUX (BETA)
# Debian 12 amd64, repositorio APT oficial de Anthropic.
RUN set -eu; \
    curl -fsSLo /usr/share/keyrings/claude-desktop-archive-keyring.asc \
        https://downloads.claude.ai/claude-desktop/key.asc; \
    fingerprint="$(gpg --show-keys --with-colons \
        /usr/share/keyrings/claude-desktop-archive-keyring.asc \
        | awk -F: '$1 == "fpr" {print $10; exit}')"; \
    test "${fingerprint}" = "31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE"; \
    printf '%s\n' \
        'deb [arch=amd64 signed-by=/usr/share/keyrings/claude-desktop-archive-keyring.asc] https://downloads.claude.ai/claude-desktop/apt/stable stable main' \
        > /etc/apt/sources.list.d/claude-desktop.list; \
    apt-get update; \
    apt-get install -y --no-install-recommends claude-desktop; \
    rm -rf /var/lib/apt/lists/*

# =============================================================================
# NODE.JS (requerido para Claude Code, Claude CLI y herramientas modernas)
# =============================================================================
RUN set -eu; \
    curl -fsSL "https://deb.nodesource.com/setup_${NODE_VERSION}.x" | bash -; \
    apt-get install -y --no-install-recommends nodejs; \
    npm install -g npm@10; \
    rm -rf /var/lib/apt/lists/*; \
    node --version; \
    npm --version

# =============================================================================
# VSCODE (Visual Studio Code - editor oficial de Microsoft)
# =============================================================================
RUN set -eu; \
    wget -qO- https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor > /usr/share/keyrings/packages.microsoft.gpg; \
    echo "deb [arch=amd64 signed-by=/usr/share/keyrings/packages.microsoft.gpg] https://packages.microsoft.com/repos/code stable main" > /etc/apt/sources.list.d/vscode.list; \
    apt-get update; \
    apt-get install -y --no-install-recommends code; \
    rm -rf /var/lib/apt/lists/*; \
    ln -sf /usr/bin/code /usr/local/bin/vscode; \
    ln -sf /usr/bin/code /usr/local/bin/code

# =============================================================================
# ANTHROPIC CLAUDE CODE CLI
# =============================================================================
# Se usa el instalador oficial y se instala fuera del home persistente.
RUN set -eu; \
    mkdir -p /opt/claude-home; \
    HOME=/opt/claude-home bash -c 'curl -fsSL https://claude.ai/install.sh | bash'; \
    test -x /opt/claude-home/.local/bin/claude; \
    ln -sf /opt/claude-home/.local/bin/claude /usr/local/bin/claude; \
    printf '%s\n' 'https://claude.ai/install.sh' > /opt/claude-home/SOURCE_URL

# =============================================================================
# ANTIMATTER / ANTIGRAVITY CLI (companion CLI del ecosistema Google)
# Nota: Antigravity CLI no tiene distribucion publica estable aun.
# Se deja el placeholder; cuando Google publique el binario o paquete npm,
# descomentar la siguiente linea y ajustar la URL/comando.
# =============================================================================
# RUN set -eu; \
#     curl -fsSL "https://antigravity.google/download?component=cli&platform=linux" -o /tmp/antigravity-cli.tar.gz; \
#     tar -xzf /tmp/antigravity-cli.tar.gz -C /usr/local/bin; \
#     rm -f /tmp/antigravity-cli.tar.gz; \
#     antigravity-cli --version

# =============================================================================
# ANTIGRAVITY IDE (IDE oficial de Google - tarball oficial Linux x64)
# =============================================================================
RUN set -eu; \
    page="$(mktemp)"; \
    archive="$(mktemp --suffix=.tar.gz)"; \
    curl -fsSL "https://antigravity.google/download?platform=linux" -o "${page}"; \
    url="$(grep -Eo 'https://[^"]+/Antigravity%20IDE\.tar\.gz' "${page}" \
        | grep '/linux-x64/' \
        | head -n 1)"; \
    test -n "${url}"; \
    mkdir -p /opt/antigravity-ide; \
    printf '%s\n' "${url}" > /opt/antigravity-ide/SOURCE_URL; \
    curl -fL "${url}" -o "${archive}"; \
    tar -xzf "${archive}" -C /opt/antigravity-ide; \
    test -x "/opt/antigravity-ide/Antigravity IDE/bin/antigravity-ide"; \
    ln -sf "/opt/antigravity-ide/Antigravity IDE/bin/antigravity-ide" /usr/local/bin/antigravity; \
    ln -sf "/opt/antigravity-ide/Antigravity IDE/bin/antigravity-ide" /usr/local/bin/antigravity-ide; \
    rm -f "${page}" "${archive}"

# =============================================================================
# USUARIO Y DIRECTORIOS
# =============================================================================
RUN groupadd --gid "${DEV_GID}" developer \
    && useradd --uid "${DEV_UID}" --gid "${DEV_GID}" \
       --create-home --shell /bin/bash developer \
    && mkdir -p \
       /workspace \
       /home/developer/.cache \
       /home/developer/.config \
       /home/developer/.local/share/keyrings \
       /home/developer/.local/bin \
       /home/developer/Desktop \
    && chown -R developer:developer /workspace /home/developer

# OPENAI CODEX CLI
# Se instala fuera de /home/developer porque ese directorio se monta como
# volumen persistente en runtime y no debe ocultar el ejecutable del sistema.
RUN set -eu; \
    mkdir -p /opt/codex-home; \
    HOME=/opt/codex-home sh -c 'curl -fsSL https://chatgpt.com/codex/install.sh | sh'; \
    test -x /opt/codex-home/.local/bin/codex; \
    ln -sf /opt/codex-home/.local/bin/codex /usr/local/bin/codex; \
    printf '%s\n' 'https://chatgpt.com/codex/install.sh' > /opt/codex-home/SOURCE_URL; \
    chown -R developer:developer /opt/codex-home

# ANTIGRAVITY CLI
# El instalador oficial publica el binario `agy`. Se instala fuera del home
# montado como volumen para conservarlo disponible durante runtime.
RUN set -eu; \
    mkdir -p /opt/agy-home; \
    HOME=/opt/agy-home bash -c 'curl -fsSL https://antigravity.google/cli/install.sh | bash'; \
    test -x /opt/agy-home/.local/bin/agy; \
    ln -sf /opt/agy-home/.local/bin/agy /usr/local/bin/agy; \
    printf '%s\n' 'https://antigravity.google/cli/install.sh' > /opt/agy-home/SOURCE_URL; \
    chown -R developer:developer /opt/agy-home

# =============================================================================
# DESKTOP ENTRIES (menu XFCE y accesos directos del escritorio)
# =============================================================================
COPY desktop-entries/ /usr/share/applications/

# =============================================================================
# SCRIPTS DE ENTRADA Y UTILIDADES
# =============================================================================
COPY --chown=developer:developer entrypoint.sh /usr/local/bin/entrypoint-ai-dev.sh
COPY --chown=developer:developer scripts/validate-environment-v1.0.sh /usr/local/bin/validate-environment-v1.0
COPY --chown=developer:developer scripts/start-antigravity-v1.0.sh /usr/local/bin/start-antigravity-v1.0
COPY --chown=developer:developer scripts/start-vscode-v1.0.sh /usr/local/bin/start-vscode-v1.0
COPY --chown=developer:developer scripts/start-claude-code-v1.0.sh /usr/local/bin/start-claude-code-v1.0
COPY --chown=developer:developer scripts/detect-wsl-v1.0.sh /usr/local/bin/detect-wsl-v1.0
COPY --chown=developer:developer scripts/validate-connectivity-v1.0.sh /usr/local/bin/validate-connectivity-v1.0

RUN chmod 0755 \
    /usr/local/bin/entrypoint-ai-dev.sh \
    /usr/local/bin/validate-environment-v1.0 \
    /usr/local/bin/start-antigravity-v1.0 \
    /usr/local/bin/start-vscode-v1.0 \
    /usr/local/bin/start-claude-code-v1.0 \
    /usr/local/bin/detect-wsl-v1.0 \
    /usr/local/bin/validate-connectivity-v1.0

USER developer
WORKDIR /workspace

EXPOSE 6080

ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/entrypoint-ai-dev.sh"]
