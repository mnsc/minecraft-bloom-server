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
LOCAL_BACKUP_DIR="${LOCAL_BACKUP_DIR:-$HOME/minecraft-bloom-server/backups}"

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
need_cmd tar

mkdir -p "$LOCAL_PROFILE_DIR" "$LOCAL_BACKUP_DIR"
mkdir -p "$LOCAL_PROFILE_DIR/world" "$LOCAL_PROFILE_DIR/world_nether" "$LOCAL_PROFILE_DIR/world_the_end" "$LOCAL_PROFILE_DIR/plugins"

TS="$(date +%F_%H%M%S)"
BACKUP_FILE="${LOCAL_BACKUP_DIR}/minecraft-${PROFILE}-${TS}.tar.gz"

echo "==> Stopping remote Minecraft service..."
ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" "sudo systemctl stop '$MCSRV_SERVICE_NAME'"

REMOTE_ACTIVE="$(ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" "cat '$MCSRV_REMOTE_SERVER_DIR/.active_profile' 2>/dev/null || true" || true)"
if [[ -n "$REMOTE_ACTIVE" && "$REMOTE_ACTIVE" != "$PROFILE" ]]; then
  echo "WARNING: Remote .active_profile is '$REMOTE_ACTIVE' but you're downloading into '$PROFILE'. Continuing."
fi

echo "==> Rsync worlds down..."
rsync -ah --delete --info=stats2,progress2 -e "$RSYNC_SSH" \
  "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}:${MCSRV_REMOTE_WORLD_DIR}/world/" \
  "$LOCAL_PROFILE_DIR/world/"

rsync -ah --delete --info=stats2,progress2 -e "$RSYNC_SSH" \
  "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}:${MCSRV_REMOTE_WORLD_DIR}/world_nether/" \
  "$LOCAL_PROFILE_DIR/world_nether/"

rsync -ah --delete --info=stats2,progress2 -e "$RSYNC_SSH" \
  "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}:${MCSRV_REMOTE_WORLD_DIR}/world_the_end/" \
  "$LOCAL_PROFILE_DIR/world_the_end/"

echo "==> Rsync plugins down..."
rsync -ah --delete --info=stats2,progress2 -e "$RSYNC_SSH" \
  "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}:${MCSRV_REMOTE_SERVER_DIR}/plugins/" \
  "$LOCAL_PROFILE_DIR/plugins/" 2>/dev/null || true

echo "==> Fetch config files down (if they exist remotely)..."
for f in "${CONFIG_FILES[@]}"; do
  if ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" "test -f '$MCSRV_REMOTE_SERVER_DIR/$f'"; then
    rsync -ah --info=stats2 -e "$RSYNC_SSH" \
      "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}:${MCSRV_REMOTE_SERVER_DIR}/$f" \
      "$LOCAL_PROFILE_DIR/$f"
  fi
done

echo "==> Creating local backup: $BACKUP_FILE"
printf "%s\n" "$PROFILE" > "$LOCAL_PROFILE_DIR/.active_profile"

tar -C "$LOCAL_PROFILE_DIR" -czf "$BACKUP_FILE" \
  .active_profile \
  world world_nether world_the_end plugins \
  $(for f in "${CONFIG_FILES[@]}"; do [[ -f "$LOCAL_PROFILE_DIR/$f" ]] && printf "%q " "$f"; done)

rm -f "$LOCAL_PROFILE_DIR/.active_profile"

echo "✅ Download + backup complete: $BACKUP_FILE"
