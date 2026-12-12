#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "usage: $0 dump <dir> | upload <dir>" >&2
  echo "  dump   pg_dump the database into <dir> (needs PGHOST, PGUSER, PGPASSWORD, PGDATABASE)" >&2
  echo "  upload copy <dir>/*.dump to s3://\$BACKUP_BUCKET/postgres/ (needs BACKUP_BUCKET)" >&2
  exit 64
}

[[ $# -eq 2 ]] || usage
mode=$1
dir=$2
[[ -d "$dir" ]] || { echo "error: $dir is not a directory" >&2; exit 2; }

case "$mode" in
  dump)
    : "${PGHOST:?PGHOST is required}" "${PGDATABASE:?PGDATABASE is required}"
    file="$dir/${PGDATABASE}-$(date -u +%Y%m%dT%H%M%SZ).dump"
    echo "dumping $PGDATABASE from $PGHOST to $file"
    pg_dump --format=custom --no-password --file="$file" "$PGDATABASE"
    pg_restore --list "$file" >/dev/null
    echo "dump ok: $(du -h "$file" | cut -f1)"
    ;;
  upload)
    : "${BACKUP_BUCKET:?BACKUP_BUCKET is required}"
    shopt -s nullglob
    files=("$dir"/*.dump)
    [[ ${#files[@]} -gt 0 ]] || { echo "error: no .dump files in $dir" >&2; exit 3; }
    for f in "${files[@]}"; do
      key="postgres/$(basename "$f")"
      aws s3 cp --only-show-errors "$f" "s3://$BACKUP_BUCKET/$key"
      aws s3api head-object --bucket "$BACKUP_BUCKET" --key "$key" >/dev/null
      echo "uploaded s3://$BACKUP_BUCKET/$key"
    done
    ;;
  *)
    usage
    ;;
esac
