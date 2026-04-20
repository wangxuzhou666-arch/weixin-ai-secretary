# 🎙️ Voice Addon — 微信语音转文字

让 Hermes 自动把你发的微信语音消息转成文字，然后按正常流程处理（灵感/日程分类）。

---

## 能做什么

- 发语音说："记个灵感，下一个项目可以加社交元素"
- Hermes 自动转文字 → 识别意图 → 写入 Obsidian
- 支持中文（faster-whisper 本地模型，**不上传到云端**）

## 启用步骤

### Step 1: 创建 Dockerfile.voice

```dockerfile
# deploy/Dockerfile.voice
FROM debian:13.4-slim

ENV PYTHONUNBUFFERED=1 DEBIAN_FRONTEND=noninteractive PIP_NO_CACHE_DIR=1

# 加装音频依赖
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        python3 python3-pip python3-dev build-essential libffi-dev \
        ripgrep procps ca-certificates curl git \
        ffmpeg libsndfile1 && \
    rm -rf /var/lib/apt/lists/*

ARG HERMES_EXTRAS="cron,cli,voice"

COPY . /opt/hermes
WORKDIR /opt/hermes

RUN pip install --no-cache-dir uv --break-system-packages && \
    uv pip install --system --break-system-packages --no-cache \
        -e ".[${HERMES_EXTRAS}]" && \
    rm -rf /root/.cache

ENV HERMES_HOME=/opt/data
VOLUME [ "/opt/data" ]
ENTRYPOINT [ "/bin/bash", "/opt/deploy/entrypoint.sh" ]
CMD [ "gateway", "start" ]
```

### Step 2: 修改 docker-compose.yaml

```yaml
services:
  hermes:
    build:
      dockerfile: deploy/Dockerfile.voice  # ← 切换
```

### Step 3: 配置 voice 模型

编辑 `config.yaml` 添加：

```yaml
voice:
  enabled: true
  engine: "faster-whisper"
  model: "small"     # tiny / base / small / medium / large
  language: "zh"
  device: "cpu"      # 或 "cuda" 如果有 GPU
```

模型大小选择：
- `tiny`: 75 MB，速度最快，中文较差
- `small`: 480 MB，速度/质量平衡 ⭐**推荐**
- `medium`: 1.5 GB，质量好
- `large`: 3 GB，最佳质量，较慢

### Step 4: 重建 + 启动

```powershell
docker compose -f deploy/docker-compose.yaml up -d --build
```

首次启动会下载 whisper 模型（从 HuggingFace），之后缓存在 Docker volume。

---

## 工作原理

```
你发语音(微信)
  ↓
Hermes weixin.py 下载语音（AES 解密）→ .amr 文件
  ↓
faster-whisper 本地模型转文字（完全离线）
  ↓
原有 obsidian_capture skill 处理
  ↓
写入 Obsidian
```

**隐私**：语音文件不上传云端，只在容器内转文字，然后删除临时文件。文字可能通过 DeepSeek 处理（如果你用 DeepSeek API）。

---

## 注意事项

- 首次下载模型需要能访问 HuggingFace（国内可能需要配置镜像）
- CPU 模式下 small 模型转 10 秒语音约 2-3 秒
- 如果语音质量差，可以升到 medium 模型
