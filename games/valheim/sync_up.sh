#!/usr/bin/env bash
# game_sync_up: push local Valheim profile to the remote host and start the server.
# Sourced and called by bgc_sync_up.sh after load_session() + build_ssh_opts().

game_sync_up() {
  local LOCAL_PROFILE_DIR="${LOCAL_PROFILES_DIR}/${PROFILE}"

  if [[ ! -d "$LOCAL_PROFILE_DIR" ]]; then
    die "Profile not found: $LOCAL_PROFILE_DIR"
  fi

  echo "==> Profile: $PROFILE"
  ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" \
    "sudo mkdir -p '${MCSRV_REMOTE_WORLD_DIR}'"

  echo "==> Stopping Valheim service (if running)..."
  ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" \
    "sudo systemctl stop '${MCSRV_SERVICE_NAME}' || true"

  mkdir -p "${LOCAL_PROFILE_DIR}/saves"

  echo "==> Rsync saves up..."
  rsync -ah --delete --info=stats2,progress2 -e "$RSYNC_SSH" \
    "${LOCAL_PROFILE_DIR}/saves/" \
    "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}:${MCSRV_REMOTE_WORLD_DIR}/"

  echo "==> Rsync server.conf up..."
  if [[ -f "${LOCAL_PROFILE_DIR}/server.conf" ]]; then
    rsync -ah --info=stats2 -e "$RSYNC_SSH" \
      "${LOCAL_PROFILE_DIR}/server.conf" \
      "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}:${MCSRV_REMOTE_SERVER_DIR}/server.conf"
  else
    echo "  (no server.conf locally — remote placeholder will be used)"
  fi

  echo "==> Marking active profile on remote..."
  ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" \
    "echo '${PROFILE}' | sudo tee '${MCSRV_REMOTE_SERVER_DIR}/.active_profile' >/dev/null"

  echo "==> Fix ownership for service user..."
  ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" \
    "sudo chown -R valheim:valheim '${MCSRV_REMOTE_SERVER_DIR}/saves' \
     '${MCSRV_REMOTE_SERVER_DIR}/server.conf' 2>/dev/null || true"

  echo "==> Starting Valheim service..."
  ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" \
    "sudo systemctl start '${MCSRV_SERVICE_NAME}'"

  echo "✅ Started Valheim server with profile: ${PROFILE}"
}
