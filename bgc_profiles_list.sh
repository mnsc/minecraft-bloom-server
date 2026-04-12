#!/usr/bin/env bash
set -euo pipefail

BGC_PROFILES_BASE="${BGC_PROFILES_BASE:-$HOME/bloom-game-control/profiles}"
GAME_FILTER="${1:-}"

if [[ ! -d "$BGC_PROFILES_BASE" ]]; then
  echo "No profiles directory found at: $BGC_PROFILES_BASE"
  exit 1
fi

shopt -s nullglob

for game_dir in "$BGC_PROFILES_BASE"/*/; do
  [[ -d "$game_dir" ]] || continue
  game="$(basename "${game_dir%/}")"
  [[ -n "$GAME_FILTER" && "$GAME_FILTER" != "$game" ]] && continue

  echo "=== $game ==="
  printf "  %-24s  %-16s  %-10s  %-6s  %-8s  %s\n" \
    "PROFILE" "LAST_MODIFIED" "SIZE" "PROPS" "PLUGINS" "PATH"
  printf "  %-24s  %-16s  %-10s  %-6s  %-8s  %s\n" \
    "------------------------" "----------------" "----------" "------" "--------" "----"

  found=0
  for dir in "$game_dir"*/; do
    [[ -d "$dir" ]] || continue
    found=1
    profile="$(basename "${dir%/}")"

    if last_file="$(find "$dir" -type f -printf '%T@ %p\n' 2>/dev/null | sort -nr | head -n1 | cut -d' ' -f2-)" \
        && [[ -n "$last_file" ]]; then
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

    printf "  %-24s  %-16s  %-10s  %-6s  %-8s  %s\n" \
      "$profile" "$last_mod" "$size" "$props" "$plugin_count" "${dir%/}"
  done

  [[ "$found" -eq 0 ]] && echo "  (no profiles)"
  echo
done
