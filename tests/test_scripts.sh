#!/usr/bin/env bash

set -euo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

assert_contains() {
  local haystack="$1"
  local needle="$2"
  if [[ "${haystack}" != *"${needle}"* ]]; then
    printf 'expected output to contain: %s\n' "${needle}" >&2
    printf 'actual output:\n%s\n' "${haystack}" >&2
    exit 1
  fi
}

install_output="$("${REPO_ROOT}/scripts/install-openshell-wsl.sh" --dry-run)"
assert_contains "${install_output}" "https://raw.githubusercontent.com/NVIDIA/OpenShell/main/install.sh"

setup_output="$(NVIDIA_API_KEY=nvapi-test "${REPO_ROOT}/scripts/setup-nemoclaw-wsl.sh" --dry-run --cleanup-stale-state)"
assert_contains "${setup_output}" "openshell gateway start --name nemoclaw"
assert_contains "${setup_output}" "openshell provider create --name nvidia-nim --type nvidia"
assert_contains "${setup_output}" "openshell inference set --provider nvidia-nim --model nvidia/nemotron-3-super-120b-a12b"
assert_contains "${setup_output}" "openshell sandbox create --name my-sandbox --from openclaw"
assert_contains "${setup_output}" "https://inference.local/v1"

gpu_check_output="$("${REPO_ROOT}/scripts/check-wsl2-gpu.sh" --dry-run --docker-smoke-test)"
assert_contains "${gpu_check_output}" "docker run --rm --gpus all"
assert_contains "${gpu_check_output}" "NemoClaw on WSL2 should still use the CPU-safe OpenShell setup"

printf 'script tests passed\n'
