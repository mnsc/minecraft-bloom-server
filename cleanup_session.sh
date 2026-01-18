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

if [[ -z "$SESSION_ID" ]]; then
  usage
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib.sh"

load_session "$SESSION_ID"

need_cmd ssh

SSH_OPTS=(-p "$MCSRV_SSH_PORT" -o BatchMode=yes -o StrictHostKeyChecking=accept-new -o ConnectTimeout=5)

if ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" "true" >/dev/null 2>&1; then
  die "Host still reachable; refusing to remove session $SESSION_ID"
fi

rm -f "$SESSION_FILE"
echo "✅ Session removed: $SESSION_FILE"
