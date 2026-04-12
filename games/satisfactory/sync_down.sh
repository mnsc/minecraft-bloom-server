#!/usr/bin/env bash
# game_sync_down: pull Satisfactory data from the remote host and create a local backup.
# Sourced and called by bgc_sync_down_and_backup.sh after load_session() + build_ssh_opts().

game_sync_down() {
  local LOCAL_PROFILE_DIR="${LOCAL_PROFILES_DIR}/${PROFILE}"
  local REMOTE_CONFIG_DIR="${MCSRV_REMOTE_SERVER_DIR}/FactoryGame/Saved/Config/LinuxServer"

  mkdir -p "${LOCAL_PROFILE_DIR}/saves" "${LOCAL_BACKUP_DIR}"

  local TS
  TS="$(date +%F_%H%M%S)"
  local BACKUP_FILE="${LOCAL_BACKUP_DIR}/${PROFILE}-${TS}.tar.gz"

  echo "==> Stopping Satisfactory service..."
  ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" \
    "sudo systemctl stop '${MCSRV_SERVICE_NAME}'"

  local REMOTE_ACTIVE
  REMOTE_ACTIVE="$(ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" \
    "cat '${MCSRV_REMOTE_SERVER_DIR}/.active_profile' 2>/dev/null || true" || true)"
  if [[ -n "$REMOTE_ACTIVE" && "$REMOTE_ACTIVE" != "$PROFILE" ]]; then
    echo "WARNING: Remote .active_profile is '${REMOTE_ACTIVE}' but downloading into '${PROFILE}'. Continuing."
  fi

  echo "==> Rsync saves down..."
  rsync -ah --delete --info=stats2,progress2 -e "$RSYNC_SSH" \
    "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}:${MCSRV_REMOTE_WORLD_DIR}/" \
    "${LOCAL_PROFILE_DIR}/saves/"

  echo "==> Fetch config files down (if they exist remotely)..."
  for f in "${CONFIG_FILES[@]}"; do
    if ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}" \
        "test -f '${REMOTE_CONFIG_DIR}/${f}'"; then
      rsync -ah --info=stats2 -e "$RSYNC_SSH" \
        "${MCSRV_REMOTE_USER}@${MCSRV_REMOTE_HOST}:${REMOTE_CONFIG_DIR}/${f}" \
        "${LOCAL_PROFILE_DIR}/${f}"
    fi
  done

  echo "==> Creating local backup: ${BACKUP_FILE}"
  printf "%s\n" "$PROFILE" > "${LOCAL_PROFILE_DIR}/.active_profile"

  tar -C "$LOCAL_PROFILE_DIR" -czf "$BACKUP_FILE" \
    .active_profile \
    saves \
    $(for f in "${CONFIG_FILES[@]}"; do [[ -f "${LOCAL_PROFILE_DIR}/${f}" ]] && printf "%q " "$f"; done)

  rm -f "${LOCAL_PROFILE_DIR}/.active_profile"

  echo "✅ Download + backup complete: ${BACKUP_FILE}"
}
