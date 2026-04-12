#!/usr/bin/env bash
# game_sync_config: push only config/plugins to the remote VM and restart the server.
# Sourced and called by bgc_sync_config_restart.sh after load_session() + build_ssh_opts().

game_sync_config() {
  local LOCAL_PROFILE_DIR="$LOCAL_PROFILES_DIR/$PROFILE"

  if [[ ! -d "$LOCAL_PROFILE_DIR" ]]; then
    die "Profile not found: $LOCAL_PROFILE_DIR"
  fi

  echo "==> Updating config/plugins for profile: $PROFILE"

  ssh "${SSH_OPTS[@]}" "$MCSRV_REMOTE_USER@$MCSRV_REMOTE_HOST" \
    "sudo systemctl stop '$MCSRV_SERVICE_NAME'"

  rsync -ah --delete -e "$RSYNC_SSH" \
    "$LOCAL_PROFILE_DIR/plugins/" \
    "$MCSRV_REMOTE_USER@$MCSRV_REMOTE_HOST:$MCSRV_REMOTE_SERVER_DIR/plugins/"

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
}
