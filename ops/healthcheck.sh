#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "usage: $0 <base-url> [retries]" >&2
  echo "  example: $0 http://203.0.113.10 10" >&2
  exit 64
}

[[ $# -ge 1 && $# -le 2 ]] || usage
base=${1%/}
retries=${2:-5}

check() {
  local path=$1 code
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 "$base$path" || true)
  if [[ "$code" == "200" ]]; then
    echo "ok   $path ($code)"
    return 0
  fi
  echo "FAIL $path ($code)" >&2
  return 1
}

for attempt in $(seq 1 "$retries"); do
  if check /healthz && check /readyz; then
    curl -s --max-time 5 "$base/info"
    echo
    exit 0
  fi
  echo "attempt $attempt/$retries failed, retrying in 5s" >&2
  sleep 5
done
echo "healthcheck failed for $base" >&2
exit 1
