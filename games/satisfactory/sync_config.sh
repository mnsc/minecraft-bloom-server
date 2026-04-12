#!/usr/bin/env bash
# game_sync_config: push only config files to the remote host and restart the server.
# Sourced and called by bgc_sync_config_restart.sh after load_session() + build_ssh_opts().

game_sync_config() {
  local LOCAL_PROFILE_DIR="${LOCAL_PROFILES_DIR}/${PROFILE}"
  local REMOTE_CONFIG_DIR="${MCSRV_REMOTE_SERVER_DIR}/FactoryGame/Saved/Config/LinuxServer"

  if [[ ! -d "$LOCAL_PROFILE_DIR" ]]; then
    die "Profile not found: $LOCAL_PROFILE_DIR"
  fi

  echo "==> Updating config for profile: ${PROFILE}"

  ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" \
    "sudo systemctl stop '${MCSRV_SERVICE_NAME}'"

  for f in "${CONFIG_FILES[@]}"; do
    if [[ -f "${LOCAL_PROFILE_DIR}/${f}" ]]; then
      rsync -ah -e "$RSYNC_SSH" \
        "${LOCAL_PROFILE_DIR}/${f}" \
        "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}:${REMOTE_CONFIG_DIR}/${f}"
    fi
  done

  ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" "
    sudo chown -R satisfactory:satisfactory '${MCSRV_REMOTE_SERVER_DIR}/FactoryGame' &&
    sudo systemctl start '${MCSRV_SERVICE_NAME}'
  "

  echo "✅ Config updated and server restarted (saves untouched)"
}
