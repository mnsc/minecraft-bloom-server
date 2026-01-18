#!/usr/bin/env bash
set -euo pipefail

PROFILE="${1:-}"
[[ -z "$PROFILE" ]] && { echo "Usage: $0 <profile>"; exit 1; }

MCSRV_REMOTE_SERVER_DIR="${MCSRV_REMOTE_SERVER_DIR:-/opt/minecraft/server}"
MCSRV_SERVICE_NAME="${MCSRV_SERVICE_NAME:-minecraft.service}"
LOCAL_PROFILES_DIR="${LOCAL_PROFILES_DIR:-$HOME/minecraft-bloom-server/profiles}"

LOCAL_PROFILE_DIR="$LOCAL_PROFILES_DIR/$PROFILE"

MCSRV_SSH_PORT="${MCSRV_SSH_PORT:-22}"
SSH_OPTS=(-p "$MCSRV_SSH_PORT" -o BatchMode=yes)
RSYNC_SSH="ssh ${SSH_OPTS[*]}"

CONFIG_FILES=(
  server.properties
  paper-global.yml
  paper-world-defaults.yml
  spigot.yml
  bukkit.yml
  permissions.yml
  ops.json
  whitelist.json
  banned-ips.json
  banned-players.json
  usercache.json
)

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
