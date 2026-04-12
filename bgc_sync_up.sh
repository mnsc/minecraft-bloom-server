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

need_cmd rsync
need_cmd ssh

LOCAL_PROFILE_DIR="${LOCAL_PROFILES_DIR}/${PROFILE}"

if [[ ! -d "$LOCAL_PROFILE_DIR" ]]; then
  die "Profile not found: $LOCAL_PROFILE_DIR"
fi

echo "==> Profile: $PROFILE"
ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" "sudo mkdir -p '$MCSRV_REMOTE_SERVER_DIR' '$MCSRV_REMOTE_WORLD_DIR'"

echo "==> Stopping remote Minecraft service (if running)..."
ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" "sudo systemctl stop '$MCSRV_SERVICE_NAME' || true"

mkdir -p "$LOCAL_PROFILE_DIR/world" "$LOCAL_PROFILE_DIR/world_nether" "$LOCAL_PROFILE_DIR/world_the_end" "$LOCAL_PROFILE_DIR/plugins"

echo "==> Rsync worlds up..."
rsync -ah --delete --info=stats2,progress2 -e "$RSYNC_SSH" \
  "$LOCAL_PROFILE_DIR/world/" \
  "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}:${MCSRV_REMOTE_WORLD_DIR}/world/"

rsync -ah --delete --info=stats2,progress2 -e "$RSYNC_SSH" \
  "$LOCAL_PROFILE_DIR/world_nether/" \
  "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}:${MCSRV_REMOTE_WORLD_DIR}/world_nether/"

rsync -ah --delete --info=stats2,progress2 -e "$RSYNC_SSH" \
  "$LOCAL_PROFILE_DIR/world_the_end/" \
  "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}:${MCSRV_REMOTE_WORLD_DIR}/world_the_end/"

echo "==> Rsync plugins up..."
rsync -ah --delete --info=stats2,progress2 -e "$RSYNC_SSH" \
  "$LOCAL_PROFILE_DIR/plugins/" \
  "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}:${MCSRV_REMOTE_SERVER_DIR}/plugins/"

echo "==> Rsync config files up (only ones you have locally)..."
for f in "${CONFIG_FILES[@]}"; do
  if [[ -f "$LOCAL_PROFILE_DIR/$f" ]]; then
    rsync -ah --info=stats2 -e "$RSYNC_SSH" \
      "$LOCAL_PROFILE_DIR/$f" \
      "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}:${MCSRV_REMOTE_SERVER_DIR}/$f"
  fi
done

echo "==> Marking active profile on remote..."
ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" \
  "echo '$PROFILE' | sudo tee '$MCSRV_REMOTE_SERVER_DIR/.active_profile' >/dev/null && sudo chown minecraft:minecraft '$MCSRV_REMOTE_SERVER_DIR/.active_profile'"

echo "==> Fix ownership for service user..."
ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" \
  "sudo chown -R minecraft:minecraft '$MCSRV_REMOTE_SERVER_DIR' '$MCSRV_REMOTE_WORLD_DIR' '$MCSRV_REMOTE_SERVER_DIR/plugins' 2>/dev/null || true"

echo "==> Starting remote Minecraft service..."
ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" "sudo systemctl start '$MCSRV_SERVICE_NAME'"

echo "✅ Started server with profile: $PROFILE"
