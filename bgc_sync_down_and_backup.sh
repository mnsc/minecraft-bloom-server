#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Usage: $0 --session-id <id>"
}

SESSION_ID=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --session-id|-s)
      SESSION_ID="${2:-}"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage
      exit 1
      ;;
  esac
done

[[ -n "$SESSION_ID" ]] || { usage; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib.sh"

load_session "$SESSION_ID"
build_ssh_opts

need_cmd rsync
need_cmd ssh
need_cmd tar

# shellcheck disable=SC1090
source "${SCRIPT_DIR}/games/${GAME}/sync_down.sh"
game_sync_down
