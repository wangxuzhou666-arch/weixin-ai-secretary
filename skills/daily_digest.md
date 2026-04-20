---
name: daily_digest
description: 每晚10点自动推送今日摘要 + 明日日程到微信
---

# 每日摘要

## 执行步骤

1. 用 `terminal` 获取今天和明天日期
2. 用 `read_file` 读取（不存在就跳过）:
   - `/mnt/vault-calendar/备忘/快速备忘.md` — 今日灵感
   - `/mnt/vault-workflow/10_Daily/{今天}.md` — 今日任务完成情况
   - `/mnt/vault-workflow/10_Daily/{明天}.md` — 明日日程
   - `/mnt/vault-calendar/短期计划/本周.md` — 本周未完成

## 输出格式（严格遵守）

直接输出以下格式，不加任何其他文字：

```
📋 {日期}

💡 灵感 {N}条
  - {简述}

✅ 完成
  - {任务}

📅 明日
  - {事项}

⏳ 本周
  - {未完成}
```

## 硬性规则

- **禁止** 思考过程（"Based on..."、"I've read..."、"Let me..."）
- **禁止** 解释性文字
- 第一个字符必须是 📋
- 没内容的区域跳过
- 每区域最多 5 条
