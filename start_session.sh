#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<EOF
Usage: $0 --id <session_id> --ip <host_or_ip> --profile <profile_name> [options]

Options:
  --game <game>           Game to run (default: minecraft)
  --user <user>           Remote SSH user (default: ubuntu)
  --port <port>           SSH port (default: 22)
  --server-dir <path>     Remote server dir (game default if omitted)
  --world-dir <path>      Remote world dir (game default if omitted)
  --service-name <name>   systemd service name (game default if omitted)
  --force                 Overwrite existing session file
  -h, --help              Show this help
EOF
}

SESSION_ID=""
HOST=""
PROFILE=""
GAME="minecraft"
MCSRV_REMOTE_USER="ubuntu"
MCSRV_SSH_PORT="22"
MCSRV_REMOTE_SERVER_DIR=""
MCSRV_REMOTE_WORLD_DIR=""
MCSRV_SERVICE_NAME=""
FORCE="false"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --id)
      SESSION_ID="${2:-}"
      shift 2
      ;;
    --ip|--host)
      HOST="${2:-}"
      shift 2
      ;;
    --profile)
      PROFILE="${2:-}"
      shift 2
      ;;
    --game)
      GAME="${2:-}"
      shift 2
      ;;
    --user)
      MCSRV_REMOTE_USER="${2:-}"
      shift 2
      ;;
    --port)
      MCSRV_SSH_PORT="${2:-}"
      shift 2
      ;;
    --server-dir)
      MCSRV_REMOTE_SERVER_DIR="${2:-}"
      shift 2
      ;;
    --world-dir)
      MCSRV_REMOTE_WORLD_DIR="${2:-}"
      shift 2
      ;;
    --service-name)
      MCSRV_SERVICE_NAME="${2:-}"
      shift 2
      ;;
    --force)
      FORCE="true"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage
      exit 1
      ;;
  esac
done

[[ -n "$SESSION_ID" ]] || { usage; exit 1; }
[[ -n "$HOST" ]] || { usage; exit 1; }
[[ -n "$PROFILE" ]] || { usage; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib.sh"

GAME_DIR="${SCRIPT_DIR}/games/${GAME}"
SETUP_SERVER="${GAME_DIR}/setup_server.sh"
[[ -d "$GAME_DIR" ]]   || die "Unknown game '${GAME}': no directory at ${GAME_DIR}"
[[ -f "$SETUP_SERVER" ]] || die "Cannot find setup_server.sh at ${SETUP_SERVER}"

need_cmd ssh
need_cmd scp

mkdir -p "$SESSIONS_DIR"
SESSION_FILE="$(session_file_for_id "$SESSION_ID")"
if [[ -f "$SESSION_FILE" && "$FORCE" != "true" ]]; then
  die "Session already exists: $SESSION_FILE (use --force to overwrite)"
fi

for f in "$SESSIONS_DIR"/*.session; do
  [[ -e "$f" ]] || break
  existing_profile="$(session_get_field "$f" "PROFILE")"
  if [[ "$existing_profile" == "$PROFILE" ]]; then
    existing_id="$(session_get_field "$f" "SESSION_ID")"
    die "Profile already in session: ${existing_id:-unknown} ($f). Clean it up first."
  fi
done

SSH_OPTS=(-p "$MCSRV_SSH_PORT" -o BatchMode=yes -o StrictHostKeyChecking=accept-new)

REMOTE_GAME_SCRIPTS_DIR="/opt/bgc/games/${GAME}"

log "Uploading game scripts to remote..."
scp -P "$MCSRV_SSH_PORT" -r "$GAME_DIR" "${MCSRV_REMOTE_USER}@${HOST}:/tmp/bgc_game"
ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${HOST}" \
  "sudo mkdir -p \"$(dirname "$REMOTE_GAME_SCRIPTS_DIR")\" && \
   sudo rm -rf \"$REMOTE_GAME_SCRIPTS_DIR\" && \
   sudo mv /tmp/bgc_game \"$REMOTE_GAME_SCRIPTS_DIR\""

log "Running setup_server.sh on remote (sudo)..."
ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${HOST}" \
  "sudo bash \"$REMOTE_GAME_SCRIPTS_DIR/setup_server.sh\""

cat > "$SESSION_FILE" <<EOF
SESSION_ID=${SESSION_ID}
GAME=${GAME}
PROFILE=${PROFILE}
MCSRV_REMOTE_HOST=${HOST}
MCSRV_REMOTE_USER=${MCSRV_REMOTE_USER}
MCSRV_SSH_PORT=${MCSRV_SSH_PORT}
$([ -n "$MCSRV_REMOTE_SERVER_DIR" ] && echo "MCSRV_REMOTE_SERVER_DIR=${MCSRV_REMOTE_SERVER_DIR}")
$([ -n "$MCSRV_REMOTE_WORLD_DIR"  ] && echo "MCSRV_REMOTE_WORLD_DIR=${MCSRV_REMOTE_WORLD_DIR}")
$([ -n "$MCSRV_SERVICE_NAME"      ] && echo "MCSRV_SERVICE_NAME=${MCSRV_SERVICE_NAME}")
EOF

chmod 600 "$SESSION_FILE"

echo
echo "✅ Session created: $SESSION_FILE"
echo "Next steps:"
echo "  ./bgc_sync_up.sh --session-id ${SESSION_ID}"
