#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib.sh"

shopt -s nullglob

sessions=("$SESSIONS_DIR"/*.session)

if [[ "${#sessions[@]}" -eq 0 ]]; then
  echo "No active sessions."
  exit 0
fi

printf "%-40s  %-12s  %-20s  %-24s  %s\n" \
  "SESSION_ID" "GAME" "PROFILE" "HOST" "SESSION_FILE"
printf "%-40s  %-12s  %-20s  %-24s  %s\n" \
  "----------------------------------------" "------------" "--------------------" "------------------------" "------------"

for f in "${sessions[@]}"; do
  id="$(session_get_field "$f" "SESSION_ID")"
  game="$(session_get_field "$f" "GAME")"
  profile="$(session_get_field "$f" "PROFILE")"
  host="$(session_get_field "$f" "MCSRV_REMOTE_HOST")"

  # Backward compat: sessions written before GAME= was added
  game="${game:-minecraft}"

  printf "%-40s  %-12s  %-20s  %-24s  %s\n" \
    "${id:-(unknown)}" "$game" "${profile:-(unknown)}" "${host:-(unknown)}" "$f"
done
