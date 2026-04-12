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
build_ssh_opts

LOCAL_PROFILE_DIR="$LOCAL_PROFILES_DIR/$PROFILE"

need_cmd rsync
need_cmd ssh

if [[ ! -d "$LOCAL_PROFILE_DIR" ]]; then
  die "Profile not found: $LOCAL_PROFILE_DIR"
fi

echo "==> Updating config/plugins for profile: $PROFILE"

ssh "${SSH_OPTS[@]}" "$MCSRV_REMOTE_USER@$MCSRV_REMOTE_HOST" "sudo systemctl stop '$MCSRV_SERVICE_NAME'"

# Plugins
rsync -ah --delete -e "$RSYNC_SSH" \
  "$LOCAL_PROFILE_DIR/plugins/" \
  "$MCSRV_REMOTE_USER@$MCSRV_REMOTE_HOST:$MCSRV_REMOTE_SERVER_DIR/plugins/"

# Config files
for f in "${CONFIG_FILES[@]}"; do
  if [[ -f "$LOCAL_PROFILE_DIR/$f" ]]; then
    rsync -ah -e "$RSYNC_SSH" \
      "$LOCAL_PROFILE_DIR/$f" \
      "$MCSRV_REMOTE_USER@$MCSRV_REMOTE_HOST:$MCSRV_REMOTE_SERVER_DIR/$f"
  fi
done

ssh "${SSH_OPTS[@]}" "$MCSRV_REMOTE_USER@$MCSRV_REMOTE_HOST" "
  sudo chown -R minecraft:minecraft '$MCSRV_REMOTE_SERVER_DIR' '$MCSRV_REMOTE_SERVER_DIR/plugins' &&
  sudo systemctl start '$MCSRV_SERVICE_NAME'
"

echo "✅ Config updated and server restarted (world data untouched)"
