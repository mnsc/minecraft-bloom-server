#!/usr/bin/env bash
# game_sync_up: push local Satisfactory profile to the remote host and start the server.
# Sourced and called by bgc_sync_up.sh after load_session() + build_ssh_opts().

game_sync_up() {
  local LOCAL_PROFILE_DIR="${LOCAL_PROFILES_DIR}/${PROFILE}"
  local REMOTE_CONFIG_DIR="${MCSRV_REMOTE_SERVER_DIR}/FactoryGame/Saved/Config/LinuxServer"

  if [[ ! -d "$LOCAL_PROFILE_DIR" ]]; then
    die "Profile not found: $LOCAL_PROFILE_DIR"
  fi

  echo "==> Profile: $PROFILE"
  ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" \
    "sudo mkdir -p '${MCSRV_REMOTE_WORLD_DIR}' '${REMOTE_CONFIG_DIR}'"

  echo "==> Stopping Satisfactory service (if running)..."
  ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" \
    "sudo systemctl stop '${MCSRV_SERVICE_NAME}' || true"

  mkdir -p "${LOCAL_PROFILE_DIR}/saves"

  echo "==> Rsync saves up..."
  rsync -ah --delete --info=stats2,progress2 -e "$RSYNC_SSH" \
    "${LOCAL_PROFILE_DIR}/saves/" \
    "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}:${MCSRV_REMOTE_WORLD_DIR}/"

  echo "==> Rsync config files up (only ones you have locally)..."
  for f in "${CONFIG_FILES[@]}"; do
    if [[ -f "${LOCAL_PROFILE_DIR}/${f}" ]]; then
      rsync -ah --info=stats2 -e "$RSYNC_SSH" \
        "${LOCAL_PROFILE_DIR}/${f}" \
        "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}:${REMOTE_CONFIG_DIR}/${f}"
    fi
  done

  echo "==> Marking active profile on remote..."
  ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" \
    "echo '${PROFILE}' | sudo tee '${MCSRV_REMOTE_SERVER_DIR}/.active_profile' >/dev/null"

  echo "==> Fix ownership for service user..."
  ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" \
    "sudo chown -R satisfactory:satisfactory '${MCSRV_REMOTE_SERVER_DIR}/FactoryGame' 2>/dev/null || true"

  echo "==> Starting Satisfactory service..."
  ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" \
    "sudo systemctl start '${MCSRV_SERVICE_NAME}'"

  echo "✅ Started Satisfactory server with profile: ${PROFILE}"
}
