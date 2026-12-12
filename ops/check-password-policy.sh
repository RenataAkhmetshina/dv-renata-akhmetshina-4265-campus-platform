#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "usage: $0 <base-url>" >&2
  echo "  calls POST <base-url>/api/admin/check-password with weak and strong passwords" >&2
  echo "  and fails if a weak one passes or a strong one is rejected" >&2
  exit 64
}

[[ $# -eq 1 ]] || usage
url="${1%/}/api/admin/check-password"

weak=(
  "password"
  "Popcorn2026"
  "MovieNight2026"
  "movienightpopcorn2026"
  "MOVIENIGHTPOPCORN2026"
  "MovieNightPopcornCinema"
)
strong=(
  "MovieNight2026Popcorn"
  "Interstellar4kFridayNight"
)

ask() {
  curl -sf --max-time 5 -H 'content-type: application/json' \
    -d "$(jq -cn --arg p "$1" '{password: $p}')" "$url" | jq -r '.ok'
}

failed=0
for p in "${weak[@]}"; do
  if [[ "$(ask "$p")" == "true" ]]; then
    echo "FAIL weak password accepted: ${#p} chars" >&2
    failed=1
  else
    echo "ok   weak password rejected (${#p} chars)"
  fi
done
for p in "${strong[@]}"; do
  if [[ "$(ask "$p")" != "true" ]]; then
    echo "FAIL strong password rejected: ${#p} chars" >&2
    failed=1
  else
    echo "ok   strong password accepted (${#p} chars)"
  fi
done
exit "$failed"
