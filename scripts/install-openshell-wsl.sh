#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

usage() {
  cat <<'EOF'
Usage: scripts/install-openshell-wsl.sh [--force] [--method binary|uv] [--dry-run]

Installs OpenShell inside WSL2 using NVIDIA's current recommended method.

Options:
  --force             Reinstall even if openshell is already present
  --method METHOD     Install method: binary (default) or uv
  --dry-run           Print commands without executing them
  -h, --help          Show this help text
EOF
}

force=0
method="binary"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --force)
      force=1
      ;;
    --method)
      shift
      [[ $# -gt 0 ]] || die "--method requires a value"
      method="$1"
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

if ! is_wsl; then
  warn "this installer targets WSL. Continuing anyway."
elif ! is_wsl2; then
  warn "this appears to be WSL1. OpenShell is intended for a Linux environment with Docker support."
fi

if command_exists openshell && [[ "${force}" != "1" ]]; then
  log "OpenShell is already installed:"
  run_cmd openshell --version
  log "Use --force to reinstall."
  exit 0
fi

case "${method}" in
  binary)
    require_cmd curl
    run_shell "curl -LsSf https://raw.githubusercontent.com/NVIDIA/OpenShell/main/install.sh | sh"
    ;;
  uv)
    require_cmd uv
    run_cmd uv tool install -U openshell
    ;;
  *)
    die "unsupported install method: ${method}"
    ;;
esac

if [[ "${DRY_RUN:-0}" == "1" ]]; then
  log "Dry run complete."
  exit 0
fi

require_cmd openshell
log "Installed OpenShell:"
run_cmd openshell --version
log "Next: make sure Docker Desktop is running, then use scripts/check-wsl2-gpu.sh or scripts/setup-nemoclaw-wsl.sh."
