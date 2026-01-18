#!/usr/bin/env bash
set -euo pipefail

PROFILE="${1:-}"
if [[ -z "$PROFILE" ]]; then
  echo "Usage: $0 <profile_name>   (e.g. world_1, world_2, creative)"
  exit 1
fi

MCSRV_REMOTE_HOST="${MCSRV_REMOTE_HOST:-your.server.example.com}"
MCSRV_REMOTE_USER="${MCSRV_REMOTE_USER:-ubuntu}"
MCSRV_SSH_PORT="${MCSRV_SSH_PORT:-22}"

MCSRV_REMOTE_SERVER_DIR="${MCSRV_REMOTE_SERVER_DIR:-/opt/minecraft/server}"
MCSRV_REMOTE_WORLD_DIR="${MCSRV_REMOTE_WORLD_DIR:-/srv/minecraft/worlds}"
MCSRV_SERVICE_NAME="${MCSRV_SERVICE_NAME:-minecraft.service}"

LOCAL_PROFILES_DIR="${LOCAL_PROFILES_DIR:-$HOME/minecraft-bloom-server/profiles}"
LOCAL_PROFILE_DIR="${LOCAL_PROFILES_DIR}/${PROFILE}"

SSH_OPTS=(-p "$MCSRV_SSH_PORT" -o BatchMode=yes -o StrictHostKeyChecking=accept-new)
RSYNC_SSH="ssh ${SSH_OPTS[*]}"

CONFIG_FILES=(
  "server.properties"
  "paper-global.yml"
  "paper-world-defaults.yml"
  "spigot.yml"
  "bukkit.yml"
  "permissions.yml"
  "ops.json"
  "whitelist.json"
  "banned-ips.json"
  "banned-players.json"
  "usercache.json"
)

need_cmd() { command -v "$1" >/dev/null 2>&1; }
need_cmd rsync
need_cmd ssh

if [[ ! -d "$LOCAL_PROFILE_DIR" ]]; then
  echo "ERROR: Profile not found: $LOCAL_PROFILE_DIR"
  echo "Create it like:"
  echo "  mkdir -p '$LOCAL_PROFILE_DIR/{world,world_nether,world_the_end,plugins}'"
  exit 1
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
