#!/usr/bin/env bash
# Install/uninstall the openclaw gateway lifecycle wrapper.
# Usage: ./install.sh [install|uninstall]

set -euo pipefail

WRAPPER_SRC="$(cd "$(dirname "$0")" && pwd)/scripts/openclaw-wrapper.sh"
WRAPPER_DST="${HOME}/.local/bin/openclaw"
LAUNCHD_PLIST="${HOME}/Library/LaunchAgents/ai.openclaw.gateway.plist"
LAUNCHD_LABEL="ai.openclaw.gateway"

install() {
    echo "==> Disabling launchd auto-start for gateway..."
    launchctl disable "gui/$(id -u)/${LAUNCHD_LABEL}" 2>/dev/null || true
    launchctl unload "$LAUNCHD_PLIST" 2>/dev/null || true

    echo "==> Stopping any running gateway..."
    pkill -x "openclaw-gateway" 2>/dev/null || true

    echo "==> Installing wrapper to ${WRAPPER_DST}..."
    mkdir -p "${HOME}/.local/bin"
    cp "$WRAPPER_SRC" "$WRAPPER_DST"
    chmod +x "$WRAPPER_DST"

    echo ""
    echo "Done. openclaw will now start/stop the gateway automatically."
    echo "Verify PATH order: ~/.local/bin must appear before nvm/node paths."
    echo "  Current: $(which openclaw)"
}

uninstall() {
    echo "==> Removing wrapper..."
    rm -f "$WRAPPER_DST"

    echo "==> Re-enabling launchd gateway service..."
    launchctl enable "gui/$(id -u)/${LAUNCHD_LABEL}" 2>/dev/null || true
    launchctl load "$LAUNCHD_PLIST" 2>/dev/null || true

    echo "==> Cleaning up session refs..."
    rm -rf "${HOME}/.openclaw/gateway-refs"
    rm -f "${HOME}/.openclaw/gateway-wrapper.pid"

    echo "Done. Gateway will now auto-start on login via launchd."
}

case "${1:-install}" in
    install)   install ;;
    uninstall) uninstall ;;
    *)
        echo "Usage: $0 [install|uninstall]"
        exit 1
        ;;
esac
