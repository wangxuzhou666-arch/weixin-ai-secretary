#!/bin/bash
# =============================================================================
# weixin-ai-secretary — container entrypoint
# Injects config, starts the schedule-reminder loop, hands off to `hermes`.
# =============================================================================
set -e

HERMES_HOME="/opt/data"
DEPLOY_DIR="/opt/deploy"
INSTALL_DIR="/opt/hermes"

echo "=========================================="
echo "[secretary] weixin-ai-secretary starting..."
echo "=========================================="

# --- 1. Ensure directory structure ---
mkdir -p "$HERMES_HOME"/{cron,sessions,logs,hooks,memories,skills,skins,plans,workspace,home}

# --- 2. Inject config files (overwrite each boot so edits propagate) ---
if [ -f "$DEPLOY_DIR/config.yaml" ]; then
    cp "$DEPLOY_DIR/config.yaml" "$HERMES_HOME/config.yaml"
    echo "[secretary] ✓ config.yaml"
fi

if [ -f "$DEPLOY_DIR/.env" ]; then
    # Load env into this shell so subprocesses (event_reminder.py) see them.
    set -a
    # shellcheck disable=SC1091
    source "$DEPLOY_DIR/.env"
    set +a
    cp "$DEPLOY_DIR/.env" "$HERMES_HOME/.env"
    chmod 600 "$HERMES_HOME/.env"
    echo "[secretary] ✓ .env (perm 600)"
fi

if [ -f "$DEPLOY_DIR/SOUL.md" ]; then
    cp "$DEPLOY_DIR/SOUL.md" "$HERMES_HOME/SOUL.md"
    echo "[secretary] ✓ SOUL.md"
fi

# --- 3. Sync skills ---
if [ -d "$DEPLOY_DIR/skills" ]; then
    cp "$DEPLOY_DIR/skills/"*.md "$HERMES_HOME/skills/" 2>/dev/null || true
    echo "[secretary] ✓ skills/"
fi

# Sync bundled upstream skills if present.
if [ -d "$INSTALL_DIR/skills" ] && [ -f "$INSTALL_DIR/tools/skills_sync.py" ]; then
    python3 "$INSTALL_DIR/tools/skills_sync.py" 2>/dev/null || true
fi

# --- 4. Verify vault mounts ---
if [ -d "/mnt/vault-calendar" ]; then
    echo "[secretary] ✓ vault-calendar mounted"
else
    echo "[secretary] ✗ vault-calendar missing — check VAULT_CALENDAR_PATH in .env"
fi

if [ -d "/mnt/vault-workflow" ]; then
    echo "[secretary] ✓ vault-workflow mounted"
else
    echo "[secretary] ✗ vault-workflow missing — check VAULT_WORKFLOW_PATH in .env"
fi

# --- 5. Schedule reminder background loop (pure script, zero LLM tokens) ---
if [ -f "$DEPLOY_DIR/event_reminder.py" ]; then
    cp "$DEPLOY_DIR/event_reminder.py" /opt/event_reminder.py
    chmod +x /opt/event_reminder.py
    echo "[secretary] ✓ event_reminder.py"
    # Check every 30 min; push ~1 hour before scheduled events.
    (while true; do sleep 1800; python3 /opt/event_reminder.py 2>&1 | head -5; done) &
    echo "[secretary] ✓ reminder loop started (every 30 min)"
fi

# --- 6. Launch ---
echo "=========================================="
echo "[secretary] launching hermes $*"
echo "=========================================="
exec hermes "$@"
