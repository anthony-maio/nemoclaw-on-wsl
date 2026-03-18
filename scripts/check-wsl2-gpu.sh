#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

usage() {
  cat <<'EOF'
Usage: scripts/check-wsl2-gpu.sh [--docker-smoke-test] [--dry-run]

Checks whether WSL2, NVIDIA drivers, and Docker Desktop GPU passthrough
look healthy. This does not imply NemoClaw GPU mode is currently safe on WSL2.

Options:
  --docker-smoke-test  Run a Docker GPU smoke test with nvidia-smi
  --dry-run            Print the smoke-test command without executing it
  -h, --help           Show this help text
EOF
}

docker_smoke_test=0
cuda_image="${CUDA_IMAGE:-nvidia/cuda:12.9.1-base-ubuntu24.04}"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --docker-smoke-test)
      docker_smoke_test=1
      ;;
    --dry-run)
      DRY_RUN=1
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      die "unknown argument: $1"
      ;;
  esac
  shift
done

if is_wsl2; then
  log "WSL2 detected."
elif is_wsl; then
  warn "WSL detected, but not WSL2."
else
  warn "WSL was not detected."
fi

if command_exists nvidia-smi; then
  log "Host GPU visibility:"
  run_cmd nvidia-smi
else
  warn "nvidia-smi is not available inside this Linux environment."
fi

if command_exists docker; then
  log "Docker version:"
  run_cmd docker version
  if docker_running; then
    log "Docker daemon is reachable."
  else
    warn "Docker is installed but the daemon is not reachable. Start Docker Desktop and retry."
  fi
else
  warn "docker is not installed in this environment."
fi

if [[ "${docker_smoke_test}" == "1" ]]; then
  require_cmd docker
  if [[ "${DRY_RUN:-0}" != "1" ]] && ! docker_running; then
    die "Docker daemon is not reachable"
  fi
  log "Docker GPU smoke test image: ${cuda_image}"
  run_cmd docker run --rm --gpus all "${cuda_image}" nvidia-smi
fi

cat <<'EOF'

Interpretation:
- If nvidia-smi works here and the Docker smoke test passes, plain WSL2 Docker GPU passthrough is likely healthy.
- NemoClaw on WSL2 should still use the CPU-safe OpenShell setup for now, because the current WSL2 onboard path forces --gpu and can create dead sandboxes.
EOF
