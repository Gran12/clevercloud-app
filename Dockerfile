# ==============================
# 📦 Base image
# ==============================
FROM ubuntu:22.04

# ==============================
# ⚙️ Environment variables
# ==============================
ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    JUPYTER_DIR=/workspace \
    TZ=UTC \
    LANG=en_US.UTF-8 \
    LC_ALL=en_US.UTF-8

# ==============================
# 🧰 System dependencies + Node.js
# ==============================
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    python3 python3-pip python3-venv \
    git curl wget ca-certificates \
    nano vim unzip zip \
    build-essential gcc g++ make \
    openssh-client sudo tini tzdata locales && \
    sed -i 's/^# *en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen 2>/dev/null || true && \
    locale-gen && \
    # Instal Node.js 20.x dari NodeSource (stabil)
    curl -fsSL https://deb.nodesource.com/setup_20.x | bash - && \
    apt-get install -y --no-install-recommends nodejs && \
    rm -rf /var/lib/apt/lists/*

# ==============================
# 🧠 Install JupyterLab 4 + Jupyter Server 2
# ==============================
RUN pip3 install --no-cache-dir \
    jupyterlab==4.* \
    jupyter-server==2.*

# ==============================
# 👤 Buat user non-root + beri sudo
# ==============================
RUN useradd -m -u 1000 -s /bin/bash app && \
    mkdir -p "${JUPYTER_DIR}" && \
    chown -R app:app "${JUPYTER_DIR}" && \
    usermod -aG sudo app && \
    echo "app ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/010-app-nopasswd && \
    chmod 440 /etc/sudoers.d/010-app-nopasswd

# ==============================
# 📁 Workspace + clone repo
# ==============================
USER app
WORKDIR ${JUPYTER_DIR}
RUN git clone --depth=1 https://github.com/nadjibunss/test.git test || true

# ==============================
# 🔐 Setup password Jupyter
# ==============================
# Ganti "bokyerthe123" dengan password yang kamu mau
RUN python3 -c "from jupyter_server.auth import passwd; print(passwd('bokyerthe123'))" > /tmp/jupyter_pass.txt
RUN export JUPYTER_HASH=$(cat /tmp/jupyter_pass.txt) && \
    echo \"${JUPYTER_HASH}\" > /home/app/.jupyter_password && \
    rm /tmp/jupyter_pass.txt

# ==============================
# 🌐 Port dan entrypoint
# ==============================
EXPOSE 8080
USER root
ENTRYPOINT ["/usr/bin/tini", "--"]

# ==============================
# 🚀 Jalankan JupyterLab
# ==============================
USER app
CMD ["bash", "-c", "jupyter lab \
    --ServerApp.ip=0.0.0.0 \
    --ServerApp.port=8080 \
    --ServerApp.root_dir=/workspace \
    --ServerApp.base_url=/ \
    --ServerApp.password=$(cat /home/app/.jupyter_password) \
    --IdentityProvider.token='' \
    --ServerApp.open_browser=False \
    --ServerApp.port_retries=0"]
