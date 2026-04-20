# 📱 Telegram Addon — 添加 Telegram 为第二个入口

让你同时可以从微信和 Telegram 发消息给同一个 Hermes 实例。好处：
- 微信记中文灵感
- Telegram 记英文灵感（或作为国外网络的备用入口）
- 两边都走同样的 obsidian_capture 逻辑

---

## 启用步骤

### Step 1: 创建 Telegram Bot

1. 微信或 Telegram 里搜 `@BotFather`
2. 发 `/newbot`，按提示创建
3. 拿到 bot token（形如 `123456:ABC-DEF...`）
4. 给自己的 Telegram bot 发一句话，然后访问 `https://api.telegram.org/bot<TOKEN>/getUpdates` 拿到你的 chat_id

### Step 2: 修改 HERMES_EXTRAS

```yaml
# docker-compose.yaml
services:
  hermes:
    build:
      args:
        HERMES_EXTRAS: "cron,cli,messaging"  # ← 加 messaging
```

### Step 3: 添加 Telegram 配置

在 `config.yaml` 的 `platforms:` 下添加：

```yaml
platforms:
  weixin:
    enabled: true
    # ... 原有配置 ...

  telegram:
    enabled: true
    token: "${TELEGRAM_BOT_TOKEN}"
    extra:
      dm_policy: "allowlist"
      allow_from:
        - "你的 Telegram user_id"
```

### Step 4: 把 token 填入 .env

```bash
# deploy/.env
TELEGRAM_BOT_TOKEN=123456:ABC-DEF...
```

### Step 5: 重建启动

```powershell
docker compose -f deploy/docker-compose.yaml up -d --build
```

---

## 同理可加

在 `HERMES_EXTRAS` 里加 `messaging` 后，同一个容器可以同时支持：
- Telegram (`python-telegram-bot`)
- Discord (`discord.py`)
- Slack (`slack-bolt`)

各自在 `config.yaml` 配置即可。

---

## 推荐策略

- **微信** = 中文灵感 + 日程（主力）
- **Telegram** = 英文思考 + 国外网络备用
- **Discord** = 朋友之间的话题
- 全部走同一个 `obsidian_capture` skill，写入同一个 Obsidian
