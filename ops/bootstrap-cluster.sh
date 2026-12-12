#!/usr/bin/env bash
set -euo pipefail

PREFIX=${PREFIX:-dv-renata-akhmetshina-4265}
ROOT=$(cd "$(dirname "$0")/.." && pwd)
VALUES="$ROOT/k8s/helm"

usage() {
  echo "usage: $0" >&2
  echo "  installs External Secrets Operator, kube-prometheus-stack, Loki and Alloy with Helm" >&2
  exit 64
}

[[ $# -eq 0 ]] || usage
for cmd in helm kubectl; do
  command -v "$cmd" >/dev/null || { echo "error: $cmd not found" >&2; exit 2; }
done
kubectl get nodes >/dev/null

helm repo add external-secrets https://charts.external-secrets.io --force-update
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts --force-update
helm repo add grafana https://grafana.github.io/helm-charts --force-update
helm repo update

helm upgrade --install "$PREFIX-eso" external-secrets/external-secrets \
  --namespace "$PREFIX-eso" --create-namespace \
  -f "$VALUES/external-secrets.yaml" --wait --timeout 10m

helm upgrade --install "$PREFIX-kps" prometheus-community/kube-prometheus-stack \
  --namespace "$PREFIX-monitoring" --create-namespace \
  -f "$VALUES/kube-prometheus-stack.yaml" --timeout 15m

helm upgrade --install "$PREFIX-loki" grafana/loki \
  --namespace "$PREFIX-logging" --create-namespace \
  -f "$VALUES/loki.yaml" --timeout 10m

helm upgrade --install "$PREFIX-alloy" grafana/alloy \
  --namespace "$PREFIX-logging" --create-namespace \
  -f "$VALUES/alloy.yaml" --wait --timeout 10m

helm list -A
