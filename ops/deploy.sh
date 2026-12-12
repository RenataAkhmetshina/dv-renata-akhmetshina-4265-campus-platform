#!/usr/bin/env bash
set -euo pipefail

PREFIX=${PREFIX:-dv-renata-akhmetshina-4265}
NS=${NS:-$PREFIX}
REGION=${AWS_REGION:-us-east-1}
ROOT=$(cd "$(dirname "$0")/.." && pwd)

usage() {
  echo "usage: $0 <image-tag> [base-url]" >&2
  echo "  deploys image <registry>/$PREFIX-app:<image-tag> (a git SHA or a semver tag, never latest)" >&2
  echo "  example: $0 3f2c1ab http://203.0.113.10" >&2
  echo "  example: $0 v1.2.0" >&2
  exit 64
}

[[ $# -ge 1 && $# -le 2 ]] || usage
tag=$1
base=${2:-}
[[ "$tag" != "latest" ]] || { echo "error: deploying 'latest' is not allowed" >&2; exit 2; }

account=$(aws sts get-caller-identity --query Account --output text)
image="$account.dkr.ecr.$REGION.amazonaws.com/$PREFIX-app:$tag"
aws ecr describe-images --region "$REGION" --repository-name "$PREFIX-app" --image-ids imageTag="$tag" >/dev/null \
  || { echo "error: $image is not in ECR" >&2; exit 3; }
echo "deploying $image"

kubectl apply -k "$ROOT/k8s/platform"

kubectl -n "$NS" create configmap "$PREFIX-db-sql" \
  --from-file="$ROOT/app/sql/postgres_roles.sql" --from-file="$ROOT/app/sql/postgres_schema.sql" \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl -n "$NS" create configmap "$PREFIX-ops-scripts" \
  --from-file="$ROOT/ops/backup.sh" --from-file="$ROOT/ops/healthcheck.sh" \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl -n "$PREFIX-monitoring" create configmap "$PREFIX-dashboard" \
  --from-file="$ROOT/monitoring/dashboards/movie-nights.json" \
  --dry-run=client -o yaml | kubectl label --local -f - grafana_dashboard=1 -o yaml | kubectl apply -f -

kubectl -n "$NS" delete job "$PREFIX-db-init" --ignore-not-found
kubectl apply -k "$ROOT/k8s/db"
kubectl -n "$NS" wait --for=condition=Ready externalsecret --all --timeout=180s
kubectl -n "$NS" rollout status statefulset "$PREFIX-postgres" --timeout=300s
kubectl -n "$NS" wait --for=condition=Complete job "$PREFIX-db-init" --timeout=300s

kubectl -n "$NS" create configmap "$PREFIX-app-release" \
  --from-literal=APP_VERSION="$tag" --from-literal=GIT_SHA="${GIT_SHA:-$tag}" \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl kustomize "$ROOT/k8s/app" \
  | sed "s#image: movie-nights-app\$#image: $image#" \
  | kubectl apply -f -
kubectl -n "$NS" wait --for=condition=Ready externalsecret --all --timeout=180s
kubectl -n "$NS" rollout status deployment "$PREFIX-app" --timeout=300s
kubectl -n "$NS" get deploy,pods -o wide

if [[ -n "$base" ]]; then
  "$ROOT/ops/healthcheck.sh" "$base" 12
fi
