#!/usr/bin/env bash
set -euo pipefail

PREFIX=${PREFIX:-dv-renata-akhmetshina-4265}
NS=${NS:-$PREFIX}
SECRET_ID="$PREFIX/db/app-rw-password"

usage() {
  echo "usage: $0 <base-url>" >&2
  echo "  rotates the app_rw password: Secrets Manager -> PostgreSQL -> ESO -> pods" >&2
  exit 64
}

[[ $# -eq 1 ]] || usage
base=$1

new=$(python3 -c 'import secrets; print("Mn" + secrets.token_urlsafe(30) + "7")')
old_version=$(aws secretsmanager describe-secret --secret-id "$SECRET_ID" \
  --query 'VersionIdsToStages' --output json | jq -r 'to_entries[] | select(.value | index("AWSCURRENT")) | .key')
echo "current secret version: $old_version"

aws secretsmanager put-secret-value --secret-id "$SECRET_ID" --secret-string "$new" >/dev/null
echo "new secret version stored in Secrets Manager"

printf "ALTER ROLE app_rw PASSWORD '%s';\n" "$new" \
  | kubectl -n "$NS" exec -i "$PREFIX-postgres-0" -c postgres -- psql -U postgres -d campus -q -v ON_ERROR_STOP=1
echo "app_rw password changed in PostgreSQL"

old_hash=$(kubectl -n "$NS" get secret "$PREFIX-app-secrets" -o jsonpath='{.data.DB_PASSWORD}' | sha256sum)
for es in "$PREFIX-app-secrets" "$PREFIX-db-secrets"; do
  kubectl -n "$NS" annotate externalsecret "$es" force-sync="$(date +%s)" --overwrite >/dev/null
done
for _ in $(seq 1 30); do
  [[ "$(kubectl -n "$NS" get secret "$PREFIX-app-secrets" -o jsonpath='{.data.DB_PASSWORD}' | sha256sum)" != "$old_hash" ]] && break
  sleep 2
done
[[ "$(kubectl -n "$NS" get secret "$PREFIX-app-secrets" -o jsonpath='{.data.DB_PASSWORD}' | sha256sum)" != "$old_hash" ]] \
  || { echo "error: Kubernetes secret was not updated by ESO" >&2; exit 3; }
echo "Kubernetes secret $PREFIX-app-secrets updated by External Secrets Operator"

kubectl -n "$NS" rollout restart deployment "$PREFIX-app"
kubectl -n "$NS" rollout status deployment "$PREFIX-app" --timeout=180s
"$(dirname "$0")/healthcheck.sh" "$base" 10
