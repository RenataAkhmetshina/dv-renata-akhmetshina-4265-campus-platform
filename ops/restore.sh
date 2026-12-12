#!/usr/bin/env bash
set -euo pipefail

PREFIX=${PREFIX:-dv-renata-akhmetshina-4265}
NS=${NS:-$PREFIX}
BUCKET=${BACKUP_BUCKET:-$PREFIX-backups}
POD=${POD:-$PREFIX-postgres-0}
DB=${DB:-campus}

usage() {
  echo "usage: $0 latest | <s3-key>" >&2
  echo "  restores the PostgreSQL database '$DB' in pod $NS/$POD from s3://$BUCKET" >&2
  echo "  example: $0 latest" >&2
  echo "  example: $0 postgres/campus-20261212T032100Z.dump" >&2
  exit 64
}

[[ $# -eq 1 ]] || usage
for cmd in aws kubectl; do
  command -v "$cmd" >/dev/null || { echo "error: $cmd not found" >&2; exit 2; }
done

key=$1
if [[ "$key" == "latest" ]]; then
  key=$(aws s3api list-objects-v2 --bucket "$BUCKET" --prefix postgres/ \
    --query 'sort_by(Contents, &LastModified)[-1].Key' --output text)
  [[ -n "$key" && "$key" != "None" ]] || { echo "error: no backups in s3://$BUCKET/postgres/" >&2; exit 3; }
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

echo "downloading s3://$BUCKET/$key"
aws s3 cp --only-show-errors "s3://$BUCKET/$key" "$tmp/restore.dump"

count() {
  kubectl -n "$NS" exec "$POD" -c postgres -- psql -U postgres -d "$DB" -tAc \
    "SELECT CASE WHEN to_regclass('public.items') IS NULL THEN 'no table' ELSE (SELECT count(*)::text FROM items) END"
}

echo "items before restore: $(count)"
kubectl -n "$NS" exec -i "$POD" -c postgres -- \
  pg_restore -U postgres -d "$DB" --clean --if-exists --exit-on-error < "$tmp/restore.dump"
echo "items after restore:  $(count)"
echo "restore of $key finished"
