#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

usage() {
  cat <<'EOF'
Usage: scripts/setup-nemoclaw-wsl.sh [options]

Sets up NemoClaw on WSL2 using the current CPU-safe OpenShell workaround.

Required environment:
  NVIDIA_API_KEY   NVIDIA NIM API key

Options:
  --gateway-name NAME      Gateway name (default: nemoclaw)
  --provider-name NAME     Provider name (default: nvidia-nim)
  --provider-type TYPE     Provider type (default: nvidia)
  --model MODEL            Model name (default: nvidia/nemotron-3-super-120b-a12b)
  --sandbox-name NAME      Sandbox name (default: my-sandbox)
  --cleanup-stale-state    Remove stale sandbox/gateway state from failed onboard attempts
  --dry-run                Print commands without executing them
  -h, --help               Show this help text
EOF
}

gateway_name="nemoclaw"
provider_name="nvidia-nim"
provider_type="nvidia"
model_name="nvidia/nemotron-3-super-120b-a12b"
sandbox_name="my-sandbox"
cleanup_stale_state=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --gateway-name)
      shift
      [[ $# -gt 0 ]] || die "--gateway-name requires a value"
      gateway_name="$1"
      ;;
    --provider-name)
      shift
      [[ $# -gt 0 ]] || die "--provider-name requires a value"
      provider_name="$1"
      ;;
    --provider-type)
      shift
      [[ $# -gt 0 ]] || die "--provider-type requires a value"
      provider_type="$1"
      ;;
    --model)
      shift
      [[ $# -gt 0 ]] || die "--model requires a value"
      model_name="$1"
      ;;
    --sandbox-name)
      shift
      [[ $# -gt 0 ]] || die "--sandbox-name requires a value"
      sandbox_name="$1"
      ;;
    --cleanup-stale-state)
      cleanup_stale_state=1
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

[[ -n "${NVIDIA_API_KEY:-}" ]] || die "NVIDIA_API_KEY is required"

if [[ -n "${ANTHROPIC_API_KEY:-}" ]]; then
  warn "ANTHROPIC_API_KEY is set. OpenClaw may silently default to Claude unless you unset it before onboarding inside the sandbox."
fi

if ! is_wsl2; then
  warn "WSL2 was not detected. This script is tuned for the WSL2 workaround path."
fi

if [[ "${DRY_RUN:-0}" != "1" ]]; then
  require_cmd openshell
  require_cmd docker
  docker_running || die "Docker daemon is not reachable. Start Docker Desktop and retry."
fi

if [[ "${cleanup_stale_state}" == "1" ]]; then
  quoted_sandbox_name="$(shell_quote "${sandbox_name}")"
  quoted_gateway_name="$(shell_quote "${gateway_name}")"
  volume_name="openshell-cluster-${gateway_name}"
  quoted_volume_name="$(shell_quote "${volume_name}")"

  run_shell "openshell sandbox delete ${quoted_sandbox_name} 2>/dev/null || true"
  run_shell "openshell gateway destroy --name ${quoted_gateway_name} 2>/dev/null || true"
  run_shell "docker volume rm ${quoted_volume_name} 2>/dev/null || true"
fi

run_cmd openshell gateway start --name "${gateway_name}"
run_cmd openshell provider create --name "${provider_name}" --type "${provider_type}" --credential "NVIDIA_API_KEY=${NVIDIA_API_KEY}"
run_cmd openshell inference set --provider "${provider_name}" --model "${model_name}"
run_cmd openshell sandbox create --name "${sandbox_name}" --from openclaw

cat <<EOF

OpenShell setup complete.

Next steps:
1. Connect to the sandbox:
   openshell sandbox connect ${sandbox_name}
2. Inside the sandbox, run:
   openclaw onboard
3. When prompted, choose Custom Provider and use:
   https://inference.local/v1

Notes:
- This script intentionally avoids --gpu. It follows the current WSL2 workaround for NemoClaw issue #208.
- If provider or sandbox creation fails because the name already exists, rerun with a different name or clean up the existing resource first.
EOF
