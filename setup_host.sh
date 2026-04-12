#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<EOF
Usage: $0 <provider> [provider-args...]

Providers:
  upcloud   Provision a new UpCloud cloud VM
  local     Validate SSH to an existing LAN machine

Examples:
  $0 upcloud --hostname mc-vm --ssh-key ~/.ssh/id_ed25519.pub
  $0 local --hostname my-laptop --ip 192.168.1.42

Run '$0 <provider> --help' for provider-specific options.
EOF
}

PROVIDER="${1:-}"

if [[ -z "$PROVIDER" ]]; then
  usage
  exit 1
fi

shift

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROVIDER_SCRIPT="${SCRIPT_DIR}/providers/${PROVIDER}/create.sh"

if [[ ! -f "$PROVIDER_SCRIPT" ]]; then
  echo "ERROR: Unknown provider '${PROVIDER}'. Available: $(ls "${SCRIPT_DIR}/providers/")" >&2
  usage
  exit 1
fi

exec bash "$PROVIDER_SCRIPT" "$@"
