# Wan2GP for NVIDIA DGX Spark (Blackwell GB10)

This project provides a highly optimized, containerized deployment of **Wan2GP** (a generative video diffusion model) tailored specifically for the **NVIDIA Grace-Blackwell (GB10)** architecture. 

It handles environment setup, hardware-specific configurations (such as unified memory optimization and clock capping to prevent Over-Current Protection shutdowns), and provides a seamless way to run the Wan2GP Gradio interface.

## Prerequisites
- NVIDIA DGX Spark (or compatible Grace-Blackwell GB10 hardware)
- Docker & Docker Compose
- `nvidia-container-toolkit` installed and configured

## Quick Start

The recommended way to launch the application and integrate with NVIDIA Sync is using the provided `start_nvidia_sync.sh` script. This script automatically applies the necessary hardware optimizations before starting the Docker container.

### 1. Configure the Launch Script
Open `start_nvidia_sync.sh` and update the `PROJECT_DIR` variable to point to your repository's absolute path:
```bash
PROJECT_DIR="/path/to/your/project/wan2gp-spark"
```

### 2. Run the Application
Execute the script to apply hardware optimizations and start the container:
```bash
./start_nvidia_sync.sh
```

The script will automatically:
- Enable GPU persistence mode for lower latency.
- Apply GPU clock capping (300-2100 MHz) to prevent OCP (Over-Current Protection) shutdowns, crucial for Blackwell stability.
- Disable swap memory to maintain Unified Memory and NVLink consistency.
- Launch the Wan2GP Gradio interface accessible at `http://<your_server_ip>:7860`.

## Inference Optimizations
The `docker-compose.yaml` is pre-configured with several runtime arguments specifically tuned for Grace-Blackwell hardware:
- `--profile 3`: Optimizes for the high-VRAM capacity available on DGX systems.
- `--fp16`: Ensures maximum performance and compatibility with Blackwell's FP16 tensor cores.
- `--attention sdpa`: Forces the use of stable PyTorch Scaled Dot-Product Attention (SDPA) over alternatives.
- `tty` & `stdin_open`: Configured to true to ensure all progress bars and interactive logs from the container are forwarded properly.

## Manual Launch (Docker Compose)
If you prefer to run the stack manually without the automation script:

```bash
docker compose up --build
```
*Note: If you run it manually, ensure you apply the necessary Grace-Blackwell hardware optimizations to prevent system instability or shutdowns.*

## Storage & Models
- **Outputs**: All generated files are persistently stored in the `./outputs` directory on the host machine.
- **Models**: The `./models` volume binding is commented out by default in `docker-compose.yaml`. This ensures that the internal submodules build safely. Once the application has successfully booted and the models have been initialized, you can uncomment the `./models:/app/models` line in `docker-compose.yaml` to persist the model weights.

## Stopping the Service
If you launched the environment via `start_nvidia_sync.sh`, simply press `Ctrl+C`. The script will intercept the shutdown signal and gracefully tear down the Docker containers.

If you ran it manually, execute:
```bash
docker compose down
```

## Troubleshooting

If you encounter any runtime errors or dependency issues with the underlying Wan2GP application, please refer to the official [Wan2GP Troubleshooting Guide](https://github.com/deepbeepmeep/Wan2GP/blob/main/docs/TROUBLESHOOTING.md) for solutions.
