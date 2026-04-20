#!/usr/bin/env python3
"""
Schedule reminder — pure script, zero LLM tokens.
Invoked every 30 min by the entrypoint background loop.

Reads the user's "task table" (任务总表.md) from the workflow vault,
finds today's timed events, and pushes a WeChat reminder ~1 hour before
each event starts (45–75 min window).

Accepted line shapes (Chinese vault convention; edit the regex below
if your format differs):
  - [ ] **4/14 周二** 18:00 — Meeting with alumni
  - [ ] **5/5 周二** 18:00-20:00 — Simulation Final `DRLB A1`
Lines without a time, or with [x] (completed), are skipped.
"""

import os
import re
import json
import logging
from datetime import datetime
from pathlib import Path

import aiohttp
import asyncio

# --- Config ---------------------------------------------------------------
# Point this at whatever file your vault uses as the master schedule.
TASK_FILE = os.environ.get("REMINDER_TASK_FILE", "/mnt/vault-workflow/任务总表.md")
REMINDER_WINDOW_MIN = 45  # minutes before event
REMINDER_WINDOW_MAX = 75
SENT_LOG = "/opt/data/cron/.reminder_sent.json"

logging.basicConfig(level=logging.INFO, format="[reminder] %(message)s")
log = logging.getLogger(__name__)


def load_sent_log() -> dict:
    """Load today's sent reminders so we don't double-send."""
    try:
        data = json.loads(Path(SENT_LOG).read_text())
        today = datetime.now().strftime("%Y-%m-%d")
        return {k: v for k, v in data.items() if v == today}
    except (FileNotFoundError, json.JSONDecodeError):
        return {}


def save_sent_log(sent: dict):
    Path(SENT_LOG).parent.mkdir(parents=True, exist_ok=True)
    Path(SENT_LOG).write_text(json.dumps(sent))


def get_today_events() -> list[tuple[str, str]]:
    """
    Parse today's timed events from the master schedule file.

    Matches:
      - [ ] **M/DD 周X** HH:MM — event
      - [ ] **M/DD 周X** HH:MM-HH:MM — event `location`
    Skips:
      - [ ] **M/DD 周X** — event (no time)
      - [x] ...                      (completed)
    """
    task_file = Path(TASK_FILE)
    if not task_file.exists():
        log.info(f"Task file not found: {task_file}")
        return []

    content = task_file.read_text(encoding="utf-8")
    now = datetime.now()
    today_month = now.month
    today_day = now.day
    events = []

    for line in content.splitlines():
        line = line.strip()

        if re.match(r"^-\s+\[x\]", line, re.IGNORECASE):
            continue

        m = re.match(
            r"^-\s+\[[ ]\]\s+"           # - [ ]
            r"\*\*(\d{1,2})/(\d{1,2})"   # **M/DD
            r"\s+周.\*\*\s+"             # 周X**
            r"(\d{1,2}:\d{2})"           # HH:MM
            r"(?:-\d{1,2}:\d{2})?"       # optional -HH:MM
            r"\s*—\s*"                    # em-dash
            r"(.+)$",                     # event name
            line,
        )
        if not m:
            continue

        event_month = int(m.group(1))
        event_day = int(m.group(2))
        time_str = m.group(3)
        event_name = m.group(4).strip()

        if event_month == today_month and event_day == today_day:
            events.append((time_str, event_name))

    return events


def filter_upcoming(events: list[tuple[str, str]]) -> list[tuple[str, str]]:
    """Keep only events in the 45–75 min window from now."""
    now = datetime.now()
    upcoming = []

    for time_str, name in events:
        h, m = map(int, time_str.split(":"))
        event_time = now.replace(hour=h, minute=m, second=0, microsecond=0)
        diff_min = (event_time - now).total_seconds() / 60

        if REMINDER_WINDOW_MIN <= diff_min <= REMINDER_WINDOW_MAX:
            upcoming.append((time_str, name))

    return upcoming


async def send_weixin(message: str):
    """Send a WeChat message through the iLink Bot API."""
    token = os.environ.get("WEIXIN_TOKEN", "")
    base_url = os.environ.get("WEIXIN_BASE_URL", "https://ilinkai.weixin.qq.com")
    chat_id = os.environ.get("WEIXIN_HOME_CHANNEL", "")
    account_id = os.environ.get("WEIXIN_ACCOUNT_ID", "")

    if not token or not chat_id:
        log.error("WEIXIN_TOKEN or WEIXIN_HOME_CHANNEL missing")
        return False

    context_token = _load_context_token(chat_id, account_id)

    url = f"{base_url}/ilink/bot/sendmessage"
    headers = {
        "Authorization": f"Bearer {token}",
        "Content-Type": "application/json",
    }

    bot_id = account_id or (token.split(":")[0] if ":" in token else "")
    payload = {
        "from_user_id": bot_id,
        "to_user_id": chat_id,
        "client_id": f"reminder_{datetime.now().strftime('%Y%m%d%H%M%S')}",
        "message_type": 1,
        "message_state": 0,
        "item_list": [
            {"item_type": 0, "text_content": message}
        ],
    }
    if context_token:
        payload["context_token"] = context_token

    try:
        async with aiohttp.ClientSession() as session:
            async with session.post(url, headers=headers, json=payload) as resp:
                if resp.status == 200:
                    log.info("WeChat message sent")
                    return True
                body = await resp.text()
                log.error(f"Send failed: {resp.status} {body}")
                return False
    except Exception as e:
        log.error(f"Send error: {e}")
        return False


def _load_context_token(chat_id: str, account_id: str) -> str | None:
    """Load the latest context_token that Hermes has cached for this chat."""
    store_paths = [
        Path(f"/opt/data/weixin_context_tokens_{account_id}.json"),
        Path("/opt/data/weixin_context_tokens.json"),
    ]
    for p in store_paths:
        if p.exists():
            try:
                data = json.loads(p.read_text())
                val = data.get(chat_id)
                if isinstance(val, str):
                    return val
                if isinstance(val, dict):
                    return val.get("token") or val.get("context_token")
            except (json.JSONDecodeError, KeyError):
                continue
    return None


def main():
    log.info(f"Checking schedule — {datetime.now().strftime('%Y-%m-%d %H:%M')}")

    events = get_today_events()
    if not events:
        log.info("No timed events today")
        return

    log.info(f"Today's events: {events}")

    upcoming = filter_upcoming(events)
    if not upcoming:
        log.info("Nothing in the 45–75 min window")
        return

    sent = load_sent_log()
    today = datetime.now().strftime("%Y-%m-%d")
    new_reminders = [(t, n) for t, n in upcoming if f"{today}_{t}" not in sent]

    if not new_reminders:
        log.info("All due reminders already sent")
        return

    lines = [f"⏰ {t} {name}" for t, name in new_reminders]
    lines.append("Starting in ~1 hour.")
    message = "\n".join(lines)

    log.info(f"Sending: {new_reminders}")
    success = asyncio.run(send_weixin(message))

    if success:
        for t, n in new_reminders:
            sent[f"{today}_{t}"] = today
        save_sent_log(sent)


if __name__ == "__main__":
    main()
