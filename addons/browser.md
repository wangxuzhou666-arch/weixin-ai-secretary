# 🌐 Browser Addon — 让 Agent 可以上网

启用后，Hermes 可以：
- 打开网页读内容（"帮我看看这个 arxiv 论文在讲什么"）
- 搜索最新信息
- 截图
- 填表单、点按钮（playwright 自动化）

⚠️ **安全警告**：启用 browser 会让 AI 能访问任意网站。确认你的 dm_policy=allowlist 严格配置，防止被恶意消息利用。

---

## 启用步骤

### Step 1: 切换到官方 Dockerfile

browser 需要 playwright + chromium，~500 MB，最简单的做法是用官方全量镜像：

```yaml
# docker-compose.yaml
services:
  hermes:
    build:
      dockerfile: Dockerfile  # ← 官方全量版
```

或者基于 minimal 派生：

```dockerfile
# Dockerfile.browser
FROM deploy/Dockerfile.minimal

# 装 Node.js + playwright 依赖
RUN apt-get update && apt-get install -y \
    nodejs npm \
    libnss3 libatk1.0-0 libatk-bridge2.0-0 libcups2 libxkbcommon0 \
    libxcomposite1 libxdamage1 libxrandr2 libgbm1 libpango-1.0-0 \
    libcairo2 libasound2 && \
    rm -rf /var/lib/apt/lists/*

# 装 playwright chromium
RUN npx playwright install --with-deps chromium --only-shell
```

### Step 2: 在 config.yaml 启用

```yaml
toolsets:
  browser: true        # ← 原本是 false
  web_search: true     # 可选：启用网络搜索
```

### Step 3: 重建

```powershell
docker compose -f deploy/docker-compose.yaml up -d --build
```

---

## 用法示例

微信发：
> 帮我总结一下这篇文章 https://arxiv.org/abs/2501.12345

Hermes 会：
1. 打开 browser
2. 访问 URL
3. 提取正文
4. LLM 总结
5. 回复摘要 + 写入 Obsidian 读书笔记

---

## 🛡️ 增强安全：沙箱限制

如果担心 browser 被滥用，可以：

```yaml
# config.yaml
browser:
  allowed_domains:
    - "arxiv.org"
    - "github.com"
    - "wikipedia.org"
  blocked_domains:
    - "*.xyz"
  max_page_size_mb: 10
  timeout_seconds: 30
```
