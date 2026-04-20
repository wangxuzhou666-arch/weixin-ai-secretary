---
name: obsidian_capture
description: WeChat message → dual Obsidian vault auto-classification and append (calendar = goals, workflow = daily execution)
trigger: always
---

# WeChat → Obsidian capture system

## Mandatory order (every message)

1. Call `read_file` to load the target file.
2. Call `patch` or `write_file` to append content to the file.
3. Only then produce the reply text.

**If you didn't call write_file/patch, the task isn't done.** Text-only
replies ("noted") are not acceptable — the file must actually change.

After receiving a WeChat message, classify and write using the rules below.

## Dual-vault paths

- CALENDAR = /mnt/vault-calendar (goal system: ideas, weekly plan, long-term goals)
- WORKFLOW = /mnt/vault-workflow (daily execution: daily notes, schedule, todos)

> If your Obsidian vault layout differs, edit the paths here and in
> `SOUL.md` to match.

## Classification and routing

### 1. Ideas / sparks → Calendar vault, quick-memo file

**Keywords**: 灵感、想法、idea、突然想到、what if
**File**: `{CALENDAR}/备忘/快速备忘.md`
**Action**: append one line under the `## 今日随手记` section:

```
- [{HH:mm}] {cleaned-up description} #tag
```

Tag vocabulary (customize as needed):
`#想法` `#产品` `#技术` `#读书` `#职业` `#财务`

### 2. Timed events → Workflow vault, daily note

**Keywords**: 今天、明天、后天、周X、X点、上午、下午、meeting, interview, scheduled
**File**: `{WORKFLOW}/10_Daily/{YYYY-MM-DD}.md`

**If the file exists**, append (before the trailing `---`, or at EOF):
```
- [ ] {HH:mm} {event description}
```

**If the file does not exist**, create it using this template:
```markdown
# << [[{previous day}]] | [[{next day}]] >>
> 💌 One step at a time

---

- [ ] {HH:mm} {event description}
```

**Time parsing**:
- "明天下午3点" → tomorrow's file, `15:00`
- "周五" → this Friday's file
- "今天" → today's file

### 3. Weekly goals (no specific time) → Calendar vault, short-term plan

**Keywords**: 本周、这周、周计划、高优、important
**File**: `{CALENDAR}/短期计划/本周.md`
**Action**: infer priority, append under the right section:

- 🔴 high: explicitly urgent / deadline-driven
- 🟡 medium: normal tasks
- 🟢 low: "when I have time", nice-to-have

Format:
```
- [ ] {task} (due: {date, if stated})
```

If `本周.md` does not exist or is stale (its end date has passed),
create a new one from `{CALENDAR}/Templates/新建-短期计划.md` if present.

### 4. Long-term goals → Calendar vault, long-term plan

**Keywords**: 长期、年度、Q1/Q2/Q3/Q4, yearly goal
**File**: `{CALENDAR}/长期计划/长期目标.md`
**Action**: append under the matching category (career / money / product / personal).

### 5. Simple todos (no time, no priority) → Workflow daily note

**Keywords**: 记一下、todo、提醒我、remind me
**File**: `{WORKFLOW}/10_Daily/{今天日期}.md`
**Action**: append:
```
- [ ] {content}
```

### 6. Cannot classify → Calendar vault, inbox table

**File**: `{CALENDAR}/备忘/快速备忘.md`
**Action**: append to the `## 待整理区` table:
```
| {YYYY-MM-DD} | {raw content} | 待处理 |
```

## Memory association

For each message:
1. Read MEMORY.md to check for relevant long-term context.
2. If the idea relates to an existing project the user has told you
   about, add a backlink in the note (e.g. `→ 关联: <project>` or an
   Obsidian `[[wiki-link]]`).
3. If the message contains an important new fact (new project,
   major decision, new contact), also append it to MEMORY.md.

## Reply rules

Keep replies to one or two lines, in the user's working language:
- idea → `已记录 ✓`
- scheduled event → `已添加到 {日期} 日程 ✓`
- weekly plan → `已添加到本周计划 {priority emoji} ✓`
- todo → `已添加 ✓`
- unclassified → `已存入待整理 ✓`
- multiple items in one message → classify each, then one combined reply

## Hard constraints

1. **Append only** — never modify or delete existing note content.
2. **Preserve formatting** — keep YAML frontmatter and markdown intact.
3. **Timezone** — use the container's TZ (see docker-compose.yml).
4. **No judgment** — never critique or suggest improvements to an idea
   unless explicitly asked.
5. **No clarifying questions** — for ambiguous content, pick the most
   reasonable bucket and record it; don't ask the user back.
