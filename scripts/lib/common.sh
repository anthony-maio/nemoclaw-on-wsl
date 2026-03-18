#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/../.." && pwd)"

log() {
  printf '%s\n' "$*"
}

warn() {
  printf 'warning: %s\n' "$*" >&2
}

die() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

command_exists() {
  command -v "$1" >/dev/null 2>&1
}

require_cmd() {
  local cmd="$1"
  command_exists "$cmd" || die "required command not found: ${cmd}"
}

is_wsl() {
  grep -qiE '(microsoft|wsl)' /proc/version 2>/dev/null
}

is_wsl2() {
  is_wsl && grep -qi 'WSL2' /proc/version 2>/dev/null
}

run_cmd() {
  if [[ "${DRY_RUN:-0}" == "1" ]]; then
    printf '+'
    printf ' %q' "$@"
    printf '\n'
    return 0
  fi

  printf '+'
  printf ' %q' "$@"
  printf '\n'
  "$@"
}

run_shell() {
  if [[ $# -ne 1 ]]; then
    die "run_shell expects exactly one argument"
  fi

  if [[ "${DRY_RUN:-0}" == "1" ]]; then
    printf '+ %s\n' "$1"
    return 0
  fi

  printf '+ %s\n' "$1"
  bash -lc "$1"
}

docker_running() {
  docker info >/dev/null 2>&1
}

shell_quote() {
  printf '%q' "$1"
}
