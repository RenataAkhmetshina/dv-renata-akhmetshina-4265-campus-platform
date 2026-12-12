#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "usage: $0 <base-url>" >&2
  exit 64
}

[[ $# -eq 1 ]] || usage
url="${1%/}/api/items"

while IFS='|' read -r title description; do
  curl -sf -H 'content-type: application/json' \
    -d "$(jq -cn --arg t "$title" --arg d "$description" '{title: $t, description: $d}')" "$url" | jq -c '{id, title}'
done <<'DATA'
Interstellar|Friday 20:00, dorm lounge, popcorn by Aruzhan
The Grand Budapest Hotel|Saturday 19:30, room 412, snacks by Dias
Spirited Away|Sunday 18:00, campus hall, tea and sweets
Inception|Next Friday 21:00, projector in the library
DATA
