#!/usr/bin/env bash
# game_sync_down: pull Minecraft data from the remote VM and create a local backup.
# Sourced and called by bgc_sync_down_and_backup.sh after load_session() + build_ssh_opts().

game_sync_down() {
  local LOCAL_PROFILE_DIR="${LOCAL_PROFILES_DIR}/${PROFILE}"

  mkdir -p "$LOCAL_PROFILE_DIR" "$LOCAL_BACKUP_DIR"
  mkdir -p "$LOCAL_PROFILE_DIR/world" "$LOCAL_PROFILE_DIR/world_nether" \
           "$LOCAL_PROFILE_DIR/world_the_end" "$LOCAL_PROFILE_DIR/plugins"

  local TS
  TS="$(date +%F_%H%M%S)"
  local BACKUP_FILE="${LOCAL_BACKUP_DIR}/${PROFILE}-${TS}.tar.gz"

  echo "==> Stopping remote Minecraft service..."
  ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" \
    "sudo systemctl stop '$MCSRV_SERVICE_NAME'"

  local REMOTE_ACTIVE
  REMOTE_ACTIVE="$(ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" \
    "cat '$MCSRV_REMOTE_SERVER_DIR/.active_profile' 2>/dev/null || true" || true)"
  if [[ -n "$REMOTE_ACTIVE" && "$REMOTE_ACTIVE" != "$PROFILE" ]]; then
    echo "WARNING: Remote .active_profile is '$REMOTE_ACTIVE' but you're downloading into '$PROFILE'. Continuing."
  fi

  echo "==> Rsync worlds down..."
  rsync -ah --delete --info=stats2,progress2 -e "$RSYNC_SSH" \
    "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}:${MCSRV_REMOTE_SERVER_DIR}/world/" \
    "$LOCAL_PROFILE_DIR/world/"

  rsync -ah --delete --info=stats2,progress2 -e "$RSYNC_SSH" \
    "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}:${MCSRV_REMOTE_SERVER_DIR}/world_nether/" \
    "$LOCAL_PROFILE_DIR/world_nether/"

  rsync -ah --delete --info=stats2,progress2 -e "$RSYNC_SSH" \
    "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}:${MCSRV_REMOTE_SERVER_DIR}/world_the_end/" \
    "$LOCAL_PROFILE_DIR/world_the_end/"

  echo "==> Rsync plugins down..."
  rsync -ah --delete --info=stats2,progress2 -e "$RSYNC_SSH" \
    "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}:${MCSRV_REMOTE_SERVER_DIR}/plugins/" \
    "$LOCAL_PROFILE_DIR/plugins/" 2>/dev/null || true

  echo "==> Fetch config files down (if they exist remotely)..."
  for f in "${CONFIG_FILES[@]}"; do
    if ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" \
        "test -f '$MCSRV_REMOTE_SERVER_DIR/$f'"; then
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
}
