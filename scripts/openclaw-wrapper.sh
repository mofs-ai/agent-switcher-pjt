#!/usr/bin/env bash
# Gateway lifecycle wrapper for openclaw.
# Starts the gateway when openclaw is invoked, stops it when no sessions remain.
#
# Install: cp scripts/openclaw-wrapper.sh ~/.local/bin/openclaw && chmod +x ~/.local/bin/openclaw
# Requires: ~/.local/bin must appear before nvm bin in PATH

REAL_OPENCLAW="/Users/choi/.nvm/versions/node/v24.12.0/bin/openclaw"
NODE="/Users/choi/.nvm/versions/node/v24.12.0/bin/node"
OPENCLAW_JS="/Users/choi/.nvm/versions/node/v24.12.0/lib/node_modules/openclaw/dist/index.js"
GATEWAY_REFS="${HOME}/.openclaw/gateway-refs"
GATEWAY_PID_FILE="${HOME}/.openclaw/gateway-wrapper.pid"
GATEWAY_PORT=18789
GATEWAY_LOG="${HOME}/.openclaw/logs/gateway.log"
GATEWAY_ERR="${HOME}/.openclaw/logs/gateway.err.log"

# Pass gateway/daemon subcommands through directly to avoid recursion
case "$1" in
    gateway|daemon) exec "$REAL_OPENCLAW" "$@" ;;
esac

mkdir -p "$GATEWAY_REFS" "${HOME}/.openclaw/logs"

gateway_running() {
    if [ -f "$GATEWAY_PID_FILE" ]; then
        local pid
        pid=$(cat "$GATEWAY_PID_FILE" 2>/dev/null)
        if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
            return 0
        fi
        rm -f "$GATEWAY_PID_FILE"
    fi
    pgrep -x "openclaw-gateway" > /dev/null 2>&1
}

if ! gateway_running; then
    NODE_EXTRA_CA_CERTS=/etc/ssl/cert.pem \
    NODE_USE_SYSTEM_CA=1 \
    OPENCLAW_GATEWAY_PORT=$GATEWAY_PORT \
    OPENCLAW_LAUNCHD_LABEL=ai.openclaw.gateway \
    OPENCLAW_SERVICE_MARKER=openclaw \
    OPENCLAW_SERVICE_KIND=gateway \
        "$NODE" "$OPENCLAW_JS" gateway --port "$GATEWAY_PORT" \
        >> "$GATEWAY_LOG" 2>> "$GATEWAY_ERR" &
    gw_pid=$!
    echo $gw_pid > "$GATEWAY_PID_FILE"
fi

# Register this session by shell PID
SESSION_FILE="${GATEWAY_REFS}/$$"
touch "$SESSION_FILE"

cleanup() {
    rm -f "$SESSION_FILE"
    local count
    count=$(ls "$GATEWAY_REFS" 2>/dev/null | wc -l | tr -d ' ')
    if [ "$count" = "0" ]; then
        # Kill by saved PID first (works even before process renames itself)
        if [ -f "$GATEWAY_PID_FILE" ]; then
            local pid
            pid=$(cat "$GATEWAY_PID_FILE" 2>/dev/null)
            if [ -n "$pid" ]; then
                kill "$pid" 2>/dev/null
                wait "$pid" 2>/dev/null
            fi
            rm -f "$GATEWAY_PID_FILE"
        fi
        # Also kill by process name for any pre-existing gateway
        pkill -x "openclaw-gateway" 2>/dev/null || true
    fi
}
trap cleanup EXIT

"$REAL_OPENCLAW" "$@"
