#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "usage: $0 <server-public-ip> [ssh-key]" >&2
  echo "  copies the k3s kubeconfig to ~/.kube/dv-renata-akhmetshina-4265.yaml" >&2
  exit 64
}

[[ $# -ge 1 && $# -le 2 ]] || usage
ip=$1
key=${2:-$HOME/.ssh/labsuser.pem}
out="$HOME/.kube/dv-renata-akhmetshina-4265.yaml"

mkdir -p "$HOME/.kube"
ssh -i "$key" -o StrictHostKeyChecking=accept-new "ubuntu@$ip" 'sudo cat /etc/rancher/k3s/k3s.yaml' \
  | sed "s/127.0.0.1/$ip/" > "$out"
chmod 600 "$out"
echo "export KUBECONFIG=$out"
KUBECONFIG=$out kubectl get nodes -o wide
