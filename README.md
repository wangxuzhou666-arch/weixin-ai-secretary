# weixin-ai-secretary · 微信 AI 秘书

Your own AI secretary that lives in WeChat. Messages you send land in
your Obsidian vault, classified into the right note. Scheduled digests
(morning brief, daily summary, weekly review) push to WeChat on cron.
No inbound ports, no group chats, allowlist-only — secure by default.

> 把微信变成你的 AI 秘书：在微信里发消息 → 自动分类写入你的 Obsidian
> 仓库 → 每天/每周定时推送摘要回微信。基于
> [NousResearch/hermes-agent](https://github.com/NousResearch/hermes-agent)
> + 本仓库的 deploy 层。

---

## What you get

- **Inbox → Obsidian**. Send any message to the bot. The agent reads
  your target file, classifies the message (idea / timed event / weekly
  plan / long-term goal / todo / unsorted), and appends to the right
  note. It **actually writes the file** — not just "noted".
- **Scheduled WeChat pushes**:
  - 08:00 daily — morning brief (today's agenda, yesterday's unfinished, weekly priorities)
  - 22:00 daily — daily digest (today's completed, tomorrow's schedule, unfinished)
  - Sun 20:00 — weekly review (migration, unfinished, insight tags)
- **Pre-event reminder** (pure Python, no LLM tokens): 45–75 min before
  any timed event in your master schedule file, you get a WeChat ping.
- **Privacy-first defaults**: allowlist only, group chats disabled,
  no shell/browser/web tools, no inbound ports.

---

## Architecture

```
                WeChat (your phone)
                       │
                       ▼
              iLink Bot API (HTTPS long-polling, outbound only)
                       │
                       ▼
┌────────────────────────────────────────────┐
│  Your VPS or local machine                 │
│                                            │
│  ┌──────────────────────────────────────┐  │
│  │  Docker: weixin-ai-secretary         │  │
│  │  (Hermes agent + custom deploy)      │  │
│  │                                      │  │
│  │  ┌──────────┐   ┌─────────────────┐  │  │
│  │  │ Gateway  │──▶│  Claude Haiku   │  │  │
│  │  │ (weixin) │   │  (tool-calling) │  │  │
│  │  └──────────┘   └─────────────────┘  │  │
│  │        │                             │  │
│  │        ▼                             │  │
│  │   obsidian_capture skill             │  │
│  │        │                             │  │
│  └────────┼─────────────────────────────┘  │
│           │                                │
│           ▼                                │
│     Obsidian vaults (bind-mounted)         │
│   ├─ vault-calendar  (ideas, goals)        │
│   └─ vault-workflow  (daily, tasks)        │
└────────────────────────────────────────────┘
           │
           ▼   (optional) git push
    Your Obsidian-Git backup repo
```

---

## Requirements

- **Docker** + Docker Compose plugin
- **Anthropic API key** (https://console.anthropic.com/ — pay-as-you-go,
  Haiku is cheap, expect <$1/month for personal use)
- **iLink bot** — a third-party WeChat bot provider. You sign up with
  them, scan a QR code with your personal WeChat, and they give you a
  bot token that can send/receive as your account. Any iLink-compatible
  provider works; set `WEIXIN_BASE_URL` accordingly.
- An **Obsidian vault** (or just empty folders — the setup script
  seeds them for you)
- Optional: a VPS (Vultr / DigitalOcean / Hetzner / …) if you want the
  bot running 24/7 independent of your laptop.

---

## Quick start — local (5 min to first message)

```bash
git clone https://github.com/wangxuzhou666-arch/weixin-ai-secretary.git
cd weixin-ai-secretary

# 1. Bootstrap config files + vault skeleton
bash scripts/setup.sh

# 2. Edit the three config files:
#    - .env                   (API keys + WeChat token + vault paths)
#    - config/config.yaml     (WeChat allowlist — add your ID)
#    - config/SOUL.md         (agent personality & vault paths)

# 3. Launch
docker compose -f docker/docker-compose.yml up -d --build

# 4. Tail logs and send a test message
docker logs -f weixin-ai-secretary
# In WeChat, message your bot: "记个灵感：测试 AI 秘书"
# Expected reply: "已记录 ✓"
# Then check your vault: vaults/calendar/备忘/快速备忘.md
```

### Finding your WeChat user ID (for the allowlist)

The very first message you send the bot will be **rejected** by the
allowlist (because it doesn't know who you are yet). Check the logs:

```bash
docker logs weixin-ai-secretary | grep from_user_id
```

Copy the `from_user_id` (looks like `oXxxxxxxxxxxxxxx@im.wechat`) into
`config/config.yaml → platforms.weixin.extra.allow_from`, then restart:

```bash
docker compose -f docker/docker-compose.yml restart
```

Send the message again — now it goes through.

---

## Quick start — VPS (runs 24/7)

Cheapest option that works: a $5/mo VPS anywhere. Vultr, DigitalOcean,
Hetzner. Ubuntu 22.04 + Docker image is easiest.

```bash
# On the VPS, as root (or a sudo user):
apt update && apt install -y git docker.io docker-compose-plugin
git clone https://github.com/<your-username>/weixin-ai-secretary.git ~/weixin-ai-secretary
cd ~/weixin-ai-secretary

# Fill in .env (see ".env + config" below)
cp .env.example .env && nano .env

# One-command deploy
bash scripts/deploy-cloud.sh
```

`deploy-cloud.sh` clones upstream hermes-agent, seeds the vault, builds
the image, starts the container, and registers the three cron jobs.

### Keeping the vault in sync between laptop and VPS

Use Obsidian Git plugin + a **private** GitHub repo. On both sides,
auto-commit + auto-push every 5 min. The VPS pulls every 5 min via
cron. Max one-way delay: ~10 min.

Sample cron on the VPS (`crontab -e`):

```
*/5 * * * * cd ~/weixin-ai-secretary/vaults/calendar && git pull --rebase --autostash 2>&1
*/5 * * * * cd ~/weixin-ai-secretary/vaults/workflow && git pull --rebase --autostash 2>&1
```

Don't point this at a public repo — your notes are private.

---

## `.env` + config, explained

### `.env`

| Variable | Purpose |
|---|---|
| `ANTHROPIC_API_KEY` | Claude API key. Haiku is the default model and is cheap; you can upgrade to Sonnet in `config/config.yaml → model.default`. |
| `WEIXIN_TOKEN` | iLink bot token. Get from your iLink provider after scanning the login QR. |
| `WEIXIN_BASE_URL` | iLink API base URL. Default works for the common provider. |
| `WEIXIN_ACCOUNT_ID` | The bot's account ID (printed in the logs once the bot is live). Fill after first boot. |
| `WEIXIN_HOME_CHANNEL` | Which WeChat chat receives scheduled reminders — usually your "File Transfer" (文件传输助手) or a private chat with yourself. |
| `VAULT_CALENDAR_PATH` | Host path to your "calendar" vault (ideas, long-term goals). |
| `VAULT_WORKFLOW_PATH` | Host path to your "workflow" vault (daily notes, tasks). |
| `TZ` | Timezone for cron and timestamps. |

### `config/config.yaml`

- `model.default` — Claude model. Haiku 4.5 is the recommended default.
- `platforms.weixin.extra.allow_from` — **the single most important
  security setting**. Only listed WeChat user IDs can message the bot.
- `toolsets` — everything except `file_operations` + `memory` is off.
  Don't turn on `shell` unless you know what you're doing.

### `config/SOUL.md`

The agent's personality and the vault-path conventions it uses when
writing. Ships with a Chinese default (the system works best when the
agent's SOUL matches the vault's language).

Edit this to change:
- How the agent replies (length, tone, language)
- Which files get appended to, under which headings
- What tag vocabulary is used (`#想法` / `#产品` / …)

Keep it in sync with `skills/obsidian_capture.md` — both describe the
routing rules and must agree.

---

## Adding scheduled skills

Three cron-driven skills ship with the repo: `morning_brief`,
`daily_digest`, `weekly_review`. They are defined in `skills/*.md` and
registered with `hermes cron create`. Register them like this:

```bash
docker exec weixin-ai-secretary hermes cron create \
  '0 8 * * *' 'Morning brief' \
  --name morning-brief --skill morning_brief --deliver weixin
```

List cron jobs: `docker exec weixin-ai-secretary hermes cron list`
Remove a job: `docker exec weixin-ai-secretary hermes cron delete <name>`

Write your own skill by dropping a new markdown file in `skills/` and
rebuilding. The top of the file is YAML frontmatter with `name:` and
`description:`; the body is the prompt the agent runs.

---

## Repo layout

```
.
├── .env.example                # secrets template — copy to .env and fill
├── README.md
├── LICENSE
│
├── config/
│   ├── config.yaml.example     # Hermes agent config
│   └── SOUL.md.example         # agent personality + vault conventions
│
├── docker/
│   ├── docker-compose.yml      # service definition
│   ├── Dockerfile.minimal      # ~600 MB image
│   └── entrypoint.sh           # config injection + reminder loop + hermes
│
├── cron/
│   └── event_reminder.py       # pure-Python pre-event reminder (zero tokens)
│
├── skills/
│   ├── morning_brief.md        # cron: 08:00 daily
│   ├── daily_digest.md         # cron: 22:00 daily
│   ├── weekly_review.md        # cron: Sun 20:00
│   └── obsidian_capture.md     # always-on message classifier
│
├── scripts/
│   ├── setup.sh                # one-time local bootstrap
│   └── deploy-cloud.sh         # VPS deploy helper
│
└── addons/                     # optional capability docs
    ├── browser.md
    ├── mcp.md
    ├── memory-graph.md
    ├── ocr.md
    ├── telegram.md
    └── voice.md
```

---

## Security posture

| Layer | Setting |
|---|---|
| Inbound network | None. The bot uses outbound long-polling to the iLink API. |
| WeChat policy | `dm_policy: allowlist` — only whitelisted IDs reach the agent. `group_policy: disabled` — group chats silently dropped. |
| Tool surface | Only `file_operations` + `memory`. Shell / browser / code execution / web search / image gen all disabled. |
| Container | `no-new-privileges`, `tmpfs:/tmp`, volumes are bind-mounts of specific files (not the whole host). |
| Secrets | `.env` is `chmod 600`, gitignored, and bind-mounted read-only. |

If you run on a VPS, close every inbound port except SSH, use SSH keys
only, and put `fail2ban` + `ufw` in front of it. The bot itself doesn't
need any open ports.

---

## Cost estimate

- Claude Haiku ≈ $0.25–1 / month for typical personal use (30–50
  messages/day + 3 scheduled digests).
- VPS ≈ $5 / month (Vultr, Hetzner, DigitalOcean).
- iLink bot: varies by provider. Some are free for personal use, some
  charge a flat monthly fee.

Total: roughly **$5–10 / month** to run 24/7.

---

## Troubleshooting

**Bot received the message but didn't reply.**
Check `docker logs`. 90% of the time it's the allowlist rejecting your
ID. Check that `from_user_id` in the log matches `allow_from` in
`config/config.yaml`.

**Bot replies with text but doesn't write the file.**
This is the most common failure mode with weaker models. Fix: make sure
`model.default` is `claude-haiku-4-5-20251001` (or better). Do **not**
switch to a model without reliable tool-calling.

**iLink session dies after ~5 days.**
That's an iLink limitation. You have to re-scan the QR. After re-scan,
**send the bot a message from your phone first** — otherwise the bot
thinks it's unregistered and silently drops outbound messages (logs
will show `success: true` but nothing arrives).

**Scheduled reminders not firing.**
Check that `WEIXIN_HOME_CHANNEL` is set and that `event_reminder.py`
finds `任务总表.md` — adjust `REMINDER_TASK_FILE` env var if you keep
your schedule elsewhere.

---

## Roadmap / ideas you can add

- **Voice messages** — enable the `voice` addon (see `addons/voice.md`)
  to have WeChat voice messages transcribed and classified.
- **OCR** — receipt / menu / screenshot → structured capture.
- **Other messengers** — same architecture works for Telegram /
  Discord / Slack; flip one flag in `config.yaml` and they light up.
- **MCP skills** — hook into external tools (Notion, Linear, …) via MCP.

Each of those lives in `addons/<name>.md` with the code changes needed.

---

## Credit

- **Author**: [Colar Wang](https://github.com/wangxuzhou666-arch) — the
  original production deployment ran on Vultr starting April 2026.
- **Foundation**: [NousResearch/hermes-agent](https://github.com/NousResearch/hermes-agent) — the underlying agent framework (Apache 2.0).
- **Inspiration**: notebook-as-interface thinking from Karpathy /
  LLM Wiki, applied to a messaging-first agent.

MIT for the deploy layer in this repo. Upstream `hermes-agent` is
Apache 2.0. Your vault content is yours.
