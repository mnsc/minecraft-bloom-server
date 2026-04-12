#!/usr/bin/env bash

LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SESSIONS_DIR="${LIB_DIR}/sessions"

die() {
  echo "ERROR: $*" >&2
  exit 1
}

log() {
  echo "==> $*"
}

need_cmd() {
  command -v "$1" >/dev/null 2>&1 || die "Missing required command: $1"
}

require_var() {
  local name="$1"
  [[ -n "${!name:-}" ]] || die "Missing required setting: $name"
}

session_file_for_id() {
  local id="$1"
  echo "$SESSIONS_DIR/${id}.session"
}

session_get_field() {
  local file="$1"
  local field="$2"
  awk -F= -v k="$field" '$1==k {sub($1"=",""); print; exit}' "$file"
}

load_session() {
  local id="$1"
  local session_file
  session_file="$(session_file_for_id "$id")"
  [[ -f "$session_file" ]] || die "Session not found: $session_file"

  set -a
  # shellcheck disable=SC1090
  . "$session_file"
  set +a

  require_var SESSION_ID
  require_var PROFILE
  require_var MCSRV_REMOTE_HOST

  if [[ "$SESSION_ID" != "$id" ]]; then
    die "Session ID mismatch (expected $id, got $SESSION_ID)"
  fi

  # Default to minecraft for backward compat with sessions written before GAME was added.
  GAME="${GAME:-minecraft}"

  # Source game-specific defaults (CONFIG_FILES, remote paths, service name, etc.).
  local game_conf="${LIB_DIR}/games/${GAME}/game.conf"
  [[ -f "$game_conf" ]] || die "Unknown game '${GAME}': no game.conf found at ${game_conf}"
  # shellcheck disable=SC1090
  source "$game_conf"

  MCSRV_REMOTE_USER="${MCSRV_REMOTE_USER:-ubuntu}"
  MCSRV_SSH_PORT="${MCSRV_SSH_PORT:-22}"
  LOCAL_PROFILES_DIR="${LOCAL_PROFILES_DIR:-$HOME/bloom-game-control/profiles/${GAME}}"
  LOCAL_BACKUP_DIR="${LOCAL_BACKUP_DIR:-$HOME/bloom-game-control/backups/${GAME}}"
  SESSION_FILE="$session_file"
}

build_ssh_opts() {
  SSH_OPTS=(-p "$MCSRV_SSH_PORT" -o BatchMode=yes -o StrictHostKeyChecking=accept-new)
  RSYNC_SSH="ssh ${SSH_OPTS[*]}"
}
