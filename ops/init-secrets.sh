#!/usr/bin/env bash
set -euo pipefail

PREFIX=${PREFIX:-dv-renata-akhmetshina-4265}
NAMES=(app/secret-key db/postgres-password db/admin-password db/app-rw-password db/app-ro-password grafana/admin-password)

usage() {
  echo "usage: $0 [--force]" >&2
  echo "  fills empty Secrets Manager placeholders $PREFIX/* with random values" >&2
  echo "  --force  generate new values even if a value already exists" >&2
  exit 64
}

force=0
case "${1:-}" in
  "") ;;
  --force) force=1 ;;
  *) usage ;;
esac

gen() {
  python3 -c 'import secrets; print("Mn" + secrets.token_urlsafe(30) + "7")'
}

for name in "${NAMES[@]}"; do
  id="$PREFIX/$name"
  aws secretsmanager describe-secret --secret-id "$id" >/dev/null \
    || { echo "error: $id does not exist, run terraform apply first" >&2; exit 2; }
  if [[ $force -eq 0 ]] && aws secretsmanager get-secret-value --secret-id "$id" >/dev/null 2>&1; then
    echo "keep $id (already has a value)"
    continue
  fi
  aws secretsmanager put-secret-value --secret-id "$id" --secret-string "$(gen)" >/dev/null
  echo "set  $id"
done
