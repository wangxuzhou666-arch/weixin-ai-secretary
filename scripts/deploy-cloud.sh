#!/bin/bash
# =============================================================================
# weixin-ai-secretary — cloud deploy helper
#
# Run this ON YOUR VPS (Vultr / DigitalOcean / etc.) after pushing your
# fork of the repo. It clones the upstream hermes-agent code alongside
# this repo and produces a ready-to-run docker compose setup.
#
# Prerequisites on the VPS:
#   - Docker (+ compose plugin) installed
#   - Git installed
#   - This repo already cloned to $HOME/weixin-ai-secretary
#   - .env filled in
# =============================================================================

set -e

REPO_DIR="${REPO_DIR:-$HOME/weixin-ai-secretary}"
HERMES_DIR="${HERMES_DIR:-$HOME/hermes-agent}"

echo "=========================================="
echo "  Cloud deploy — weixin-ai-secretary"
echo "=========================================="

# --- 1. Clone upstream hermes-agent if missing ---
echo "[1/4] Ensuring upstream hermes-agent is cloned..."
if [ ! -d "$HERMES_DIR" ]; then
    git clone --depth 1 https://github.com/NousResearch/hermes-agent.git "$HERMES_DIR"
    echo "  ✓ cloned"
else
    echo "  · already present at $HERMES_DIR"
fi

# --- 2. Make sure .env exists ---
if [ ! -f "$REPO_DIR/.env" ]; then
    echo "  ✗ $REPO_DIR/.env missing. Run scripts/setup.sh first and fill it in."
    exit 1
fi

# --- 3. Seed vault skeleton (run scripts/setup.sh if not done) ---
echo "[2/4] Seeding vault skeleton..."
bash "$REPO_DIR/scripts/setup.sh"

# --- 4. Build & start ---
echo "[3/4] Building Docker image + starting container..."
cd "$REPO_DIR"
docker compose -f docker/docker-compose.yml up -d --build

# --- 5. Register cron jobs (optional) ---
echo "[4/4] Registering scheduled skills (morning brief / daily digest / weekly review)..."
sleep 3  # give the container a moment

docker exec weixin-ai-secretary hermes cron create \
    '0 8 * * *' 'Morning brief' \
    --name morning-brief --skill morning_brief --deliver weixin 2>/dev/null || true

docker exec weixin-ai-secretary hermes cron create \
    '0 22 * * *' 'Daily digest' \
    --name daily-digest --skill daily_digest --deliver weixin 2>/dev/null || true

docker exec weixin-ai-secretary hermes cron create \
    '0 20 * * 0' 'Weekly review' \
    --name weekly-review --skill weekly_review --deliver weixin 2>/dev/null || true

echo ""
echo "=========================================="
echo "  Deploy complete."
echo "=========================================="
echo ""
echo "  Logs:          docker logs -f weixin-ai-secretary"
echo "  Restart:       docker compose -f docker/docker-compose.yml restart"
echo "  Stop:          docker compose -f docker/docker-compose.yml down"
echo "  List cron:     docker exec weixin-ai-secretary hermes cron list"
echo ""
