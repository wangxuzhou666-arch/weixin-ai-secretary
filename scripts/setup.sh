#!/bin/bash
# =============================================================================
# weixin-ai-secretary — first-time local setup
# Run once after cloning. Creates config/.env files from examples and
# scaffolds empty Obsidian vault folders.
# =============================================================================

set -e

cd "$(dirname "$0")/.."
ROOT="$(pwd)"

echo "=========================================="
echo "  weixin-ai-secretary — local setup"
echo "=========================================="

# --- 1. Bootstrap config files from examples ---
echo "[1/3] Creating local config files (if missing)..."

if [ ! -f "$ROOT/.env" ]; then
    cp "$ROOT/.env.example" "$ROOT/.env"
    chmod 600 "$ROOT/.env"
    echo "  ✓ created .env (chmod 600) — edit it before running docker compose"
else
    echo "  · .env exists, leaving it alone"
fi

if [ ! -f "$ROOT/config/config.yaml" ]; then
    cp "$ROOT/config/config.yaml.example" "$ROOT/config/config.yaml"
    echo "  ✓ created config/config.yaml"
else
    echo "  · config/config.yaml exists, leaving it alone"
fi

if [ ! -f "$ROOT/config/SOUL.md" ]; then
    cp "$ROOT/config/SOUL.md.example" "$ROOT/config/SOUL.md"
    echo "  ✓ created config/SOUL.md"
else
    echo "  · config/SOUL.md exists, leaving it alone"
fi

# --- 2. Seed Obsidian vault skeleton (only the folders; you fill the notes) ---
echo "[2/3] Seeding Obsidian vault skeleton..."

mkdir -p "$ROOT/vaults/calendar/备忘" \
         "$ROOT/vaults/calendar/短期计划" \
         "$ROOT/vaults/calendar/长期计划" \
         "$ROOT/vaults/calendar/Templates" \
         "$ROOT/vaults/workflow/10_Daily" \
         "$ROOT/vaults/workflow/00_System"

if [ ! -f "$ROOT/vaults/calendar/备忘/快速备忘.md" ]; then
cat > "$ROOT/vaults/calendar/备忘/快速备忘.md" << 'VAULT_EOF'
---
类型: 快速备忘
---

# 快速备忘

> Ideas / one-liners land here. Organize later.

---

## 今日随手记

-

---

## 待整理区

| 时间 | 内容 | 处理方式 |
|------|------|----------|
| — | — | — |

---

## 标签

- `#想法` `#产品` `#技术` `#读书` `#职业` `#财务`
VAULT_EOF
    echo "  ✓ vaults/calendar/备忘/快速备忘.md"
fi

if [ ! -f "$ROOT/vaults/workflow/任务总表.md" ]; then
cat > "$ROOT/vaults/workflow/任务总表.md" << 'TASK_EOF'
# 任务总表

> The event_reminder.py script reads this file every 30 min. Any line
> matching `- [ ] **M/DD 周X** HH:MM — event` triggers a WeChat reminder
> ~1 hour before the event.

## 本周日程

- [ ] **4/20 周一** 10:00 — example meeting
TASK_EOF
    echo "  ✓ vaults/workflow/任务总表.md"
fi

# --- 3. Next steps ---
echo ""
echo "[3/3] Next steps:"
echo ""
echo "  1. Edit .env:                  nano .env"
echo "  2. Edit config/config.yaml:    fill allow_from with your WeChat ID"
echo "  3. (Optional) Edit config/SOUL.md to personalize the agent"
echo "  4. Build and launch:"
echo ""
echo "     docker compose -f docker/docker-compose.yml up -d --build"
echo ""
echo "  5. First message: send any message to your bot via WeChat."
echo "     Check the logs to find your WeChat user ID:"
echo ""
echo "     docker logs weixin-ai-secretary | grep from_user_id"
echo ""
echo "     Put that ID into config/config.yaml → allow_from."
echo ""
echo "=========================================="
