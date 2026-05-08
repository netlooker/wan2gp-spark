#!/usr/bin/env bash

# === Configuration ===
WAN_PORT=7860
# Update this path to the location of your wan2gp-spark project directory
PROJECT_DIR="/path/to/your/project/wan2gp-spark"

# === GPU & System Optimizations (Spark/GB10 Specific) ===
apply_spark_optimizations() {
  echo "========================================================"
  echo "⚡ Applying DGX Spark (GB10) optimizations..."
  
  # Persistence mode for lower latency
  sudo nvidia-smi -pm 1 >/dev/null 2>&1
  
  # Clock capping: Vital for Wan2.2 to prevent OCP (Over-Current Protection) shutdowns
  # Range 300-2100MHz is the "Goldilocks" zone for Blackwell stability
  sudo nvidia-smi -lgc 300,2100 >/dev/null 2>&1
  
  # Disable swap: Critical for Unified Memory/NVLink consistency
  sudo swapoff -a >/dev/null 2>&1
  
  echo "   GPU Clocks: 300-2100 MHz (OCP Protection Active)"
  echo "   Unified Memory: Optimized (Swap Disabled)"
  echo "========================================================"
}

cleanup() {
  echo ""
  echo "🛑 Shutdown signal received. Powering down Wan2GP..."
  cd "${PROJECT_DIR}" || exit 1
  docker compose down >/dev/null 2>&1
  exit 0
}

trap cleanup INT TERM HUP QUIT EXIT

# Start workflow
apply_spark_optimizations

cd "${PROJECT_DIR}" || exit 1
echo "🚀 Launching Wan2GP on Grace Blackwell..."
docker compose up &

APP_PID=$!

echo "⏳ Waiting for Gradio interface (Building kernels for sm_121)..."
while ! curl -sf http://localhost:${WAN_PORT}/ >/dev/null 2>&1; do
  sleep 5
done

echo "========================================================"
echo "✅ WAN2GP IS ONLINE!"
echo "🖥️  URL: http://$(hostname -I | awk '{print $1}'):${WAN_PORT}"
echo "========================================================"

wait $APP_PID
