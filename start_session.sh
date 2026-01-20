#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<EOF
Usage: $0 --id <session_id> --ip <host_or_ip> --profile <profile_name> [options]

Options:
  --user <user>           Remote SSH user (default: ubuntu)
  --port <port>           SSH port (default: 22)
  --server-dir <path>     Remote server dir (default: /opt/minecraft/server)
  --world-dir <path>      Remote world dir (default: /srv/minecraft/worlds)
  --service-name <name>   systemd service name (default: minecraft.service)
  --force                 Overwrite existing session file
  -h, --help              Show this help
EOF
}

SESSION_ID=""
HOST=""
PROFILE=""
MCSRV_REMOTE_USER="ubuntu"
MCSRV_SSH_PORT="22"
MCSRV_REMOTE_SERVER_DIR="/opt/minecraft/server"
MCSRV_REMOTE_WORLD_DIR="/srv/minecraft/worlds"
MCSRV_SERVICE_NAME="minecraft.service"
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

SERVER_SCRIPTS_DIR="${SCRIPT_DIR}/server_scripts"
SETUP_PAPER="${SERVER_SCRIPTS_DIR}/setup_paper.sh"
[[ -f "$SETUP_PAPER" ]] || die "Cannot find setup_paper.sh at $SETUP_PAPER"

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

REMOTE_SERVER_SCRIPTS_DIR="/opt/minecraft/scripts"

log "Uploading server_scripts to remote..."
scp -P "$MCSRV_SSH_PORT" -r "$SERVER_SCRIPTS_DIR" "${MCSRV_REMOTE_USER}@${HOST}:/tmp/server_scripts"
ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${HOST}" \
  "sudo mkdir -p \"$REMOTE_SERVER_SCRIPTS_DIR\" && \
   sudo rm -rf \"$REMOTE_SERVER_SCRIPTS_DIR\" && \
   sudo mv /tmp/server_scripts \"$REMOTE_SERVER_SCRIPTS_DIR\""

log "Running setup_paper.sh on remote (sudo)..."
ssh "${SSH_OPTS[@]}" "${MCSRV_REMOTE_USER}@${HOST}" \
  "sudo bash \"$REMOTE_SERVER_SCRIPTS_DIR/setup_paper.sh\""

cat > "$SESSION_FILE" <<EOF
SESSION_ID=${SESSION_ID}
PROFILE=${PROFILE}
MCSRV_REMOTE_HOST=${HOST}
MCSRV_REMOTE_USER=${MCSRV_REMOTE_USER}
MCSRV_SSH_PORT=${MCSRV_SSH_PORT}
MCSRV_REMOTE_SERVER_DIR=${MCSRV_REMOTE_SERVER_DIR}
MCSRV_REMOTE_WORLD_DIR=${MCSRV_REMOTE_WORLD_DIR}
MCSRV_SERVICE_NAME=${MCSRV_SERVICE_NAME}
EOF

chmod 600 "$SESSION_FILE"

echo
echo "✅ Session created: $SESSION_FILE"
echo "Next steps:"
echo "  ./mc_sync_up.sh --session-id ${SESSION_ID}"
