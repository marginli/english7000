# 使用穩定的 Node 20 (Debian 基礎)
FROM node:20-slim

# 設定環境變數，避免安裝過程出現互動提示
ENV DEBIAN_FRONTEND=noninteractive

# 安裝基本工具、Python 以及常用開發工具
# 我們將所有安裝指令整合在一起，並在結束後清理快取以縮小映像檔體積
RUN apt-get update && apt-get install -y \
    git \
    curl \
    ca-certificates \
    # --- Python 相關 ---
    python3 \
    python3-pip \
    python3-venv \
    python3-dev \
    # --- 常用開發工具 ---
    vim \
    nano \
    wget \
    build-essential \
    procps \
    htop \
    unzip \
    && rm -rf /var/lib/apt/lists/*

# 建立 python 軟連結，這樣你可以直接用 python 指令
RUN ln -s /usr/bin/python3 /usr/bin/python

# 更新 pip
RUN python -m pip install --upgrade pip --break-system-packages

# 安裝 Claude Code
RUN npm install -g @anthropic-ai/claude-code

# 設定工作目錄
WORKDIR /app

# 預設啟動指令
# 注意：如果你希望進去後是 Shell 而不是直接跑 claude，可以改用 CMD ["/bin/bash"]
ENTRYPOINT ["claude"]
