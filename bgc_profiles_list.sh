#!/usr/bin/env bash
set -euo pipefail

LOCAL_PROFILES_DIR="${LOCAL_PROFILES_DIR:-$HOME/minecraft-bloom-server/profiles}"

if [[ ! -d "$LOCAL_PROFILES_DIR" ]]; then
  echo "No profiles directory found at: $LOCAL_PROFILES_DIR"
  exit 1
fi

printf "%-24s  %-16s  %-10s  %-6s  %-8s  %s\n" "PROFILE" "LAST_MODIFIED" "SIZE" "PROPS" "PLUGINS" "PATH"
printf "%-24s  %-16s  %-10s  %-6s  %-8s  %s\n" "------------------------" "----------------" "----------" "------" "--------" "----"

shopt -s nullglob

for dir in "$LOCAL_PROFILES_DIR"/*/; do
  profile="$(basename "${dir%/}")"

  if last_file="$(find "$dir" -type f -printf '%T@ %p\n' 2>/dev/null | sort -nr | head -n1 | cut -d' ' -f2-)" && [[ -n "$last_file" ]]; then
    last_mod="$(date -r "$last_file" '+%Y-%m-%d %H:%M')"
  else
    last_mod="$(date -r "$dir" '+%Y-%m-%d %H:%M')"
  fi

  size="$(du -sh "$dir" 2>/dev/null | awk '{print $1}')"

  props="no"
  [[ -f "${dir}server.properties" ]] && props="yes"

  plugin_count="0"
  if [[ -d "${dir}plugins" ]]; then
    plugin_count="$(find "${dir}plugins" -maxdepth 1 -type f -name '*.jar' 2>/dev/null | wc -l | tr -d ' ')"
  fi

  printf "%-24s  %-16s  %-10s  %-6s  %-8s  %s\n" \
    "$profile" "$last_mod" "$size" "$props" "$plugin_count" "${dir%/}"
done
