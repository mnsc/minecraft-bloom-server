#!/usr/bin/env bash
# game_sync_config: push server.conf to the remote host and restart the server.
# Sourced and called by bgc_sync_config_restart.sh after load_session() + build_ssh_opts().

game_sync_config() {
  local LOCAL_PROFILE_DIR="${LOCAL_PROFILES_DIR}/${PROFILE}"

  if [[ ! -d "$LOCAL_PROFILE_DIR" ]]; then
    die "Profile not found: $LOCAL_PROFILE_DIR"
  fi

  if [[ ! -f "${LOCAL_PROFILE_DIR}/server.conf" ]]; then
    die "No server.conf found at ${LOCAL_PROFILE_DIR}/server.conf"
  fi

  echo "==> Updating server.conf for profile: ${PROFILE}"

  ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" \
    "sudo systemctl stop '${MCSRV_SERVICE_NAME}'"

  rsync -ah -e "$RSYNC_SSH" \
    "${LOCAL_PROFILE_DIR}/server.conf" \
    "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}:${MCSRV_REMOTE_SERVER_DIR}/server.conf"

  ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" "
    sudo chown valheim:valheim '${MCSRV_REMOTE_SERVER_DIR}/server.conf' &&
    sudo systemctl start '${MCSRV_SERVICE_NAME}'
  "

  echo "✅ server.conf updated and server restarted (saves untouched)"
}
