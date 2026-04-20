# 🔌 MCP Addon — 接入任意 MCP 服务器

MCP (Model Context Protocol) 是 Anthropic 推的开放协议，让 AI 可以接入任何符合标准的工具服务器。

加上 MCP 后，你的 Hermes 可以：
- 读写 Notion 数据库
- 查询 PostgreSQL/SQLite
- 调用 GitHub API
- 访问 Google Drive / Gmail
- 任何其他 MCP 服务器

---

## 启用步骤

### Step 1: 修改 HERMES_EXTRAS

```yaml
# docker-compose.yaml
args:
  HERMES_EXTRAS: "cron,cli,mcp"
```

### Step 2: 配置 MCP 服务器

在 `config.yaml` 添加：

```yaml
mcp:
  servers:
    # 示例 1: Notion
    notion:
      command: "npx"
      args: ["-y", "@notionhq/notion-mcp"]
      env:
        NOTION_API_KEY: "${NOTION_API_KEY}"

    # 示例 2: GitHub
    github:
      command: "npx"
      args: ["-y", "@modelcontextprotocol/server-github"]
      env:
        GITHUB_TOKEN: "${GITHUB_TOKEN}"

    # 示例 3: Obsidian（真的读写你的 vault）
    obsidian:
      command: "npx"
      args: ["-y", "obsidian-mcp", "/mnt/vault-calendar"]
```

### Step 3: 在 skill 里用

```markdown
---
name: weekly_notion_sync
---

每周日执行：
1. 读 /mnt/vault-calendar/短期计划/本周.md 的完成情况
2. 通过 mcp.notion 写入 Notion 的「周报」数据库
3. 回复总结
```

---

## 启用 Node.js（MCP 大多是 JS 写的）

因为 MCP 服务器多数用 `npx` 启动，需要在镜像里装 Node.js：

```dockerfile
# Dockerfile.mcp
FROM debian:13.4-slim

RUN apt-get update && apt-get install -y \
    python3 python3-pip python3-dev build-essential libffi-dev \
    ripgrep procps ca-certificates curl git \
    nodejs npm && \
    rm -rf /var/lib/apt/lists/*

ARG HERMES_EXTRAS="cron,cli,mcp"
# ... 其余同 minimal ...
```

然后 `docker-compose.yaml` 里：
```yaml
build:
  dockerfile: deploy/Dockerfile.mcp
```
