#!/usr/bin/env bash
set -euo pipefail

# providers/local/create.sh
#
# "Creates" a local-network server session by verifying SSH connectivity to an
# existing LAN host. No VM is provisioned — the machine must already be
# reachable. Outputs the same next-steps footer as providers/upcloud/create.sh.

usage() {
  cat <<EOF
Usage: $0 --hostname <name> --ip <host_or_ip> [options]

Options:
  --user <user>     SSH user to connect as (default: ubuntu)
  --port <port>     SSH port (default: 22)
  --ssh-key <path>  Path to SSH private key for the connectivity test (optional)
  --game <game>     Game to pass through to start_session.sh hint (default: minecraft)
  -h, --help        Show this help
EOF
}

HOSTNAME=""
HOST=""
USER="ubuntu"
PORT="22"
SSH_KEY=""
GAME="minecraft"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --hostname)
      HOSTNAME="${2:-}"
      shift 2
      ;;
    --ip|--host)
      HOST="${2:-}"
      shift 2
      ;;
    --user)
      USER="${2:-}"
      shift 2
      ;;
    --port)
      PORT="${2:-}"
      shift 2
      ;;
    --ssh-key)
      SSH_KEY="${2:-}"
      shift 2
      ;;
    --game)
      GAME="${2:-}"
      shift 2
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

[[ -n "$HOSTNAME" ]] || { usage; exit 1; }
[[ -n "$HOST" ]] || { usage; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/../../lib.sh"

need_cmd ssh

SSH_OPTS=(-p "$PORT" -o BatchMode=yes -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10)
if [[ -n "$SSH_KEY" ]]; then
  SSH_OPTS+=(-i "$SSH_KEY")
fi

log "Testing SSH connectivity to ${USER}@${HOST}..."
if ssh "${SSH_OPTS[@]}" "${USER}@${HOST}" "true" >/dev/null 2>&1; then
  log "SSH connectivity verified."
else
  die "Cannot reach ${USER}@${HOST} via SSH. Check that the host is up and SSH is configured."
fi

echo
echo "✅ Local host ready."
echo "Hostname: $HOSTNAME"
echo "IPv4:     $HOST"
echo
echo "Next steps:"
echo "  ./start_session.sh --id $HOSTNAME --ip $HOST --profile <profile> --game $GAME"
