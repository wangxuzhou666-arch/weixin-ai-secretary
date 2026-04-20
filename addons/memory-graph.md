# 🕸️ Memory Graph Addon — 构建灵感知识图谱

让 Hermes 自动给你的每条灵感建立双向链接，形成 Zettelkasten 式的知识网络。

---

## 能做什么

- 每次记灵感时，Hermes 自动搜索过去相关灵感
- 在新笔记里插入 `[[双向链接]]`
- 每周生成一张 mermaid 图，可视化想法聚类
- 识别"孤岛灵感"（没有任何连接的），提示你手动整理或删除

---

## 工作原理

```
新灵感来到
  ↓
向量化（sentence-transformers 本地模型）
  ↓
与过去所有灵感做相似度检索（FAISS / Chroma）
  ↓
相似度 > 0.7 的前 3 条 → 在新笔记里加 [[链接]]
  ↓
写入 vault，同时更新向量索引
```

---

## 启用步骤

### Step 1: Dockerfile.graph

```dockerfile
FROM debian:13.4-slim
# ... 基础依赖同 minimal ...

ARG HERMES_EXTRAS="cron,cli"
COPY . /opt/hermes
WORKDIR /opt/hermes

RUN pip install --no-cache-dir uv --break-system-packages && \
    uv pip install --system --break-system-packages --no-cache \
        -e ".[${HERMES_EXTRAS}]" \
        sentence-transformers chromadb && \
    rm -rf /root/.cache
```

### Step 2: 添加 graph skill

`deploy/skills/memory_graph.md`:

```markdown
---
name: memory_graph
description: 为新灵感查找相关过去灵感并建立双链
---

# 知识图谱构建

每次 obsidian_capture 写入灵感前，先：

1. 读取 ~/.hermes/memories/embeddings.db（chromadb）
2. 向量化当前灵感内容
3. 检索 top 3 相似灵感（相似度 > 0.7）
4. 在新灵感的末尾追加：
   ```
   → 相关: [[旧灵感1]] [[旧灵感2]] [[旧灵感3]]
   ```
5. 把当前灵感存入 chromadb
```

### Step 3: 周末回顾时生成图谱

添加 cron 任务：

```json
{
  "name": "生成周度灵感图谱",
  "schedule": "0 20 * * 0",
  "skills": ["generate_mindmap"],
  "deliver": "weixin"
}
```

`deploy/skills/generate_mindmap.md`:
```markdown
读过去 7 天所有灵感 + 双链数据 → 生成 mermaid 图 → 写入 /mnt/vault-calendar/图谱/{日期}.md → 微信推送预览
```

---

## 示例输出

```mermaid
graph TD
  A[好友对赌应用] --> B[社交 accountability]
  A --> C[游戏化机制]
  B --> D[烹饪挑战应用]
  C --> D
  E[量化投资策略] --> F[首席经济学家报告]
```

**价值**：当你有 500+ 灵感时，这个图谱帮你发现隐藏的连接，可能孵化新产品想法。
