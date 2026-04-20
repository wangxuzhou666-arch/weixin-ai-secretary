# Addons — Hermes 扩展功能包

每个 addon 是一个**能力模块**，可以按需启用。启用后重建镜像即可生效。

---

## 📋 可用 Addons

| Addon | 能力 | 复杂度 | 大小增量 |
|-------|------|-------|---------|
| [voice.md](./voice.md) | 微信语音消息自动转文字 | ⭐ 简单 | +200 MB |
| [ocr.md](./ocr.md) | 图片 OCR（识别截图、名片、手写笔记）| ⭐⭐ 中等 | +300 MB |
| [telegram.md](./telegram.md) | 添加 Telegram 平台 | ⭐ 简单 | +50 MB |
| [browser.md](./browser.md) | Agent 可以打开网页、抓取内容 | ⭐⭐⭐ 复杂 | +500 MB |
| [mcp.md](./mcp.md) | 接入 MCP 服务器（Notion/GitHub/数据库）| ⭐⭐ 中等 | +30 MB |
| [memory-graph.md](./memory-graph.md) | 构建灵感知识图谱 | ⭐⭐⭐ 复杂 | +100 MB |

---

## 🎯 启用 Addon 的三种方式

### 方式 1: 修改 HERMES_EXTRAS（最简单）

只需要装 Python 包的 addon：

```yaml
# docker-compose.yaml
services:
  hermes:
    build:
      args:
        HERMES_EXTRAS: "cron,cli,voice"  # ← 加 voice
```

然后：
```powershell
docker compose -f deploy/docker-compose.yaml up -d --build
```

### 方式 2: 切换到官方全量镜像（全功能）

```yaml
# docker-compose.yaml
services:
  hermes:
    build:
      dockerfile: Dockerfile  # ← 改成官方 Dockerfile
```

这会拉官方镜像（~3 GB），包含所有平台 + playwright + whatsapp。

### 方式 3: 自定义 Dockerfile（精确控制）

如果需要额外的系统依赖（如 `ffmpeg`、`tesseract-ocr`），基于 `Dockerfile.minimal` 派生：

```dockerfile
# Dockerfile.voice
FROM debian:13.4-slim
# ... 基础镜像同 Dockerfile.minimal ...

# 加装 voice 需要的系统包
RUN apt-get update && apt-get install -y \
    ffmpeg \
    libsndfile1 && \
    rm -rf /var/lib/apt/lists/*

ARG HERMES_EXTRAS="cron,cli,voice"
# ... 后续同 minimal ...
```

然后 docker-compose 指向新 Dockerfile：
```yaml
build:
  dockerfile: deploy/Dockerfile.voice
```

---

## 🔌 添加新 Skill（不需要重建镜像）

Skill = AI 能力的自然语言定义，**改了立刻生效，不用重建镜像**。

只需要：
1. 在 `deploy/skills/` 创建 `your_skill.md`
2. 重启容器（不是重建）：
   ```powershell
   docker compose -f deploy/docker-compose.yaml restart
   ```

详见 [../skills/README.md](../skills/README.md)

---

## 🗓️ 添加定时任务（Cron）

1. 编辑 `deploy/cron-jobs.json`（见 [../cron-jobs.json](../cron-jobs.json) 示例）
2. 重启容器

```json
[
  {
    "name": "每晚10点摘要",
    "schedule": "0 22 * * *",
    "skills": ["daily_digest"],
    "deliver": "weixin"
  }
]
```

---

## 💡 自己写 Addon

Addon 本质上就是一个 markdown 文档，描述：
1. 要装什么 Python 包（`HERMES_EXTRAS`）
2. 要装什么系统包（apt-get）
3. 要加什么 skill（`skills/*.md`）
4. 要加什么配置（`config.yaml` 片段）
5. 使用示例

参考 [voice.md](./voice.md) 作为模板。
