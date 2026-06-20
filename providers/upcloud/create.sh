#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<EOF
Usage: $0 --hostname <name> --ssh-key <path_or_key> [options]

Options:
  --zone <zone>             UpCloud zone (default: se-sto1)
  --title <title>           Server title (default: hostname)
  --plan <plan>             UpCloud plan (default: DEV-2xCPU-8GB)
  --os <template>           OS template title or UUID
                            (default: Ubuntu Server 24.04 LTS (Noble Numbat))
  --os-storage-size <GiB>   OS storage size in GiB (default: template minimum)
  --ssh-key <path_or_key>   SSH public key file or key string (repeatable)
  --label <key=value>       Label for the server (repeatable)
  -h, --help                Show this help
EOF
}

ZONE="se-sto1"
HOSTNAME=""
TITLE=""
PLAN="DEV-2xCPU-8GB"
OS="Ubuntu Server 24.04 LTS (Noble Numbat)"
OS_STORAGE_SIZE=""
SSH_KEYS=()
LABELS=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --zone)
      ZONE="${2:-}"
      shift 2
      ;;
    --hostname)
      HOSTNAME="${2:-}"
      shift 2
      ;;
    --title)
      TITLE="${2:-}"
      shift 2
      ;;
    --plan)
      PLAN="${2:-}"
      shift 2
      ;;
    --os)
      OS="${2:-}"
      shift 2
      ;;
    --os-storage-size)
      OS_STORAGE_SIZE="${2:-}"
      shift 2
      ;;
    --ssh-key|--ssh-keys)
      SSH_KEYS+=("${2:-}")
      shift 2
      ;;
    --label)
      LABELS+=("${2:-}")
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
[[ "${#SSH_KEYS[@]}" -gt 0 ]] || { echo "Missing --ssh-key"; usage; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/../../lib.sh"

need_cmd upctl
need_cmd jq

if [[ -z "$TITLE" ]]; then
  TITLE="$HOSTNAME"
fi

normalize_key() {
  local key="$1"
  if [[ "$key" == "~/"* ]]; then
    key="$HOME/${key#~/}"
  fi
  echo "$key"
}

CREATE_CMD=(upctl server create -o json --zone "$ZONE" --hostname "$HOSTNAME" --plan "$PLAN" --title "$TITLE")
if [[ -n "$OS" ]]; then
  CREATE_CMD+=(--os "$OS")
fi
if [[ -n "$OS_STORAGE_SIZE" ]]; then
  CREATE_CMD+=(--os-storage-size "$OS_STORAGE_SIZE")
fi
CREATE_CMD+=(--wait)

for key in "${SSH_KEYS[@]}"; do
  CREATE_CMD+=(--ssh-keys "$(normalize_key "$key")")
done

for label in "${LABELS[@]}"; do
  CREATE_CMD+=(--label "$label")
done

log "Creating UpCloud server..."
CREATE_JSON="$("${CREATE_CMD[@]}")"

SERVER_UUID="$(echo "$CREATE_JSON" | jq -r '.server.uuid // .uuid // empty')"
if [[ -z "$SERVER_UUID" ]]; then
  echo "$CREATE_JSON"
  die "Unable to parse server UUID from upctl output."
fi

PUBLIC_IP="$(echo "$CREATE_JSON" | jq -r '
  (.server.ip_addresses // .ip_addresses // [])
  | map(select((.access=="public" or .access=="public_ipv4") and (.family=="IPv4" or .family=="ipv4")) | .address)
  | .[0] // empty
')"
if [[ -z "$PUBLIC_IP" ]]; then
  die "Public IPv4 not found for server $SERVER_UUID."
fi

echo
echo "✅ Server created."
echo "Server UUID: $SERVER_UUID"
echo "Public IPv4: $PUBLIC_IP"
echo
echo "Next steps:"
echo "  ./start_session.sh --id $SERVER_UUID --ip $PUBLIC_IP --profile <profile>"
