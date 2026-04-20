# 🖼️ OCR Addon — 图片文字识别

发图片给 Hermes（截图、名片、手写笔记、菜单），自动识别文字并按正常流程处理。

---

## 能做什么

- 📷 发 Slack/WhatsApp 截图 → 提取重要信息 → 写入备忘
- 📇 拍名片 → 解析姓名/公司/联系方式 → 追加到「找工作/reachout的人.md」
- ✍️ 拍手写笔记 → 转 markdown → 写入日历 vault
- 🍽️ 拍菜单 → 结构化提取 → 存进购物清单 / 菜谱库

---

## 启用步骤

### Step 1: Dockerfile.ocr

```dockerfile
FROM debian:13.4-slim

ENV PYTHONUNBUFFERED=1 DEBIAN_FRONTEND=noninteractive PIP_NO_CACHE_DIR=1

RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 python3-pip python3-dev build-essential libffi-dev \
    ripgrep procps ca-certificates curl git \
    tesseract-ocr tesseract-ocr-chi-sim tesseract-ocr-chi-tra \
    libtesseract-dev && \
    rm -rf /var/lib/apt/lists/*

ARG HERMES_EXTRAS="cron,cli"
COPY . /opt/hermes
WORKDIR /opt/hermes

RUN pip install --no-cache-dir uv --break-system-packages && \
    uv pip install --system --break-system-packages --no-cache \
        -e ".[${HERMES_EXTRAS}]" \
        pytesseract pillow && \
    rm -rf /root/.cache

ENV HERMES_HOME=/opt/data
ENTRYPOINT [ "/bin/bash", "/opt/deploy/entrypoint.sh" ]
CMD [ "gateway", "start" ]
```

### Step 2: 添加 OCR skill

`deploy/skills/ocr_capture.md`:

```markdown
---
name: ocr_capture
description: 收到图片时，用 tesseract 提取文字，按意图分类写入
trigger: on_media_image
---

# 图片 OCR 处理

当用户发送图片时：
1. 用 pytesseract 读取图片文字：`pytesseract.image_to_string(img, lang='chi_sim+eng')`
2. 把提取的文字作为输入，调用 obsidian_capture skill 的分类逻辑
3. 回复识别结果 + 写入位置

## 特殊识别

- 如果图片包含"姓名"+"电话"或"邮箱" → 视为名片，写入 Workflow/找工作/reachout的人.md
- 如果图片包含大量 `- [ ]` 或条目 → 视为任务清单，写入 Daily note
- 否则 → 视为普通笔记，写入备忘
```

### Step 3: 替代方案（用云端 OCR）

如果不想装 tesseract（500MB），可以用阿里云/百度 OCR API：

```markdown
---
name: ocr_capture_cloud
---

使用百度 OCR API：
- API endpoint: https://aip.baidubce.com/rest/2.0/ocr/v1/accurate_basic
- 需要 .env 中配置 BAIDU_OCR_AK / BAIDU_OCR_SK
```

但这样图片会上传到云端，不符合零泄露原则。

---

## 推荐配置

- **高隐私场景**（身份证、名片、密钥截图）: 用本地 tesseract
- **低敏场景**（菜单、书籍、截图）: 云端 OCR 更准
