# Base image: ARM64 + CUDA 13.1 on Ubuntu 22.04
FROM nvidia/cuda:13.1.0-devel-ubuntu22.04

ENV DEBIAN_FRONTEND=noninteractive
ENV TORCH_CUDA_ARCH_LIST="12.1"
ENV FORCE_CUDA="1"
ENV CUDA_HOME=/usr/local/cuda
ENV PYTORCH_CUDA_ALLOC_CONF="expandable_segments:True,max_split_size_mb:512"
ENV PYTHONPATH="${PYTHONPATH}:/app"

# 1. System Deps + FFmpeg 4
RUN apt-get update && apt-get install -y software-properties-common && \
    add-apt-repository ppa:deadsnakes/ppa -y && \
    apt-get update && apt-get install -y --no-install-recommends \
    git curl ca-certificates wget ffmpeg \
    python3.11 python3.11-venv python3.11-dev \
    build-essential ninja-build cmake pkg-config \
    libcudnn9-cuda-13 libcudnn9-dev-cuda-13 \
    libavcodec-dev libavformat-dev libavfilter-dev libavdevice-dev libavutil-dev \
    && rm -rf /var/lib/apt/lists/*

# 2. Virtual Env
ENV VENV=/opt/venv
RUN python3.11 -m venv $VENV
ENV PATH="$VENV/bin:$PATH"
RUN pip install -U pip setuptools wheel

# 3. Clone RECURSIVE (Fixes the missing models.wan error)
WORKDIR /app
RUN git clone --recursive https://github.com/deepbeepmeep/Wan2GP.git .

# 4. PyTorch & SageAttention
RUN pip install --no-cache-dir torch==2.10.0 torchvision torchaudio --extra-index-url https://download.pytorch.org/whl/cu130
RUN pip install --no-build-isolation "git+https://github.com/thu-ml/SageAttention@main" || true

# 5. Official Microsoft ONNX Fix
RUN pip install --pre --extra-index-url https://aiinfra.pkgs.visualstudio.com/PublicPackages/_packaging/ort-cuda-13-nightly/pypi/simple/ onnxruntime-gpu==1.25.0.dev20260331005

# 6. Decord Build + Library Path Fix
RUN git clone --recursive https://github.com/dmlc/decord.git /opt/decord && \
    cd /opt/decord && mkdir build && cd build && \
    cmake .. -DUSE_CUDA=0 -DCMAKE_BUILD_TYPE=Release && \
    make -j$(nproc) && cd ../python && python3.11 setup.py install && \
    cp /opt/decord/build/libdecord.so /opt/venv/lib/python3.11/site-packages/decord/

# 7. Final Cleanup & Requirements
RUN sed -i 's/rembg\[gpu\]/rembg/g' requirements.txt && \
    sed -i '/onnxruntime/d' requirements.txt && \
    sed -i '/decord/d' requirements.txt && \
    sed -i '/taichi/d' requirements.txt && \
    pip install --no-cache-dir -r requirements.txt

# 8. Missing dependencies (smplfitter) per upstream issue #1203
RUN pip install https://github.com/deepbeepmeep/smplfitter/releases/download/v0.2.10/smplfitter-0.2.10-py3-none-any.whl

EXPOSE 7860
CMD ["python", "wgp.py", "--listen", "0.0.0.0"]

