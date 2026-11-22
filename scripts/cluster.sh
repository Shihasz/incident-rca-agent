#!/usr/bin/env bash
set -euo pipefail

CLUSTER_NAME="rca"
CONFIG_FILE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/deploy/kind/kind-config.yaml"

usage() {
  echo "Usage: $0 {up|down|status}"
}

cluster_exists() {
  kind get clusters 2>/dev/null | grep -qx "${CLUSTER_NAME}"
}

case "${1:-}" in
  up)
    if cluster_exists; then
      echo "Cluster '${CLUSTER_NAME}' already exists."
    else
      kind create cluster --config "${CONFIG_FILE}"
    fi
    kubectl config use-context "kind-${CLUSTER_NAME}"
    kubectl wait --for=condition=Ready nodes --all --timeout=120s
    ;;
  down)
    if cluster_exists; then
      kind delete cluster --name "${CLUSTER_NAME}"
    else
      echo "Cluster '${CLUSTER_NAME}' does not exist."
    fi
    ;;
  status)
    if cluster_exists; then
      kubectl --context "kind-${CLUSTER_NAME}" get nodes -o wide
    else
      echo "Cluster '${CLUSTER_NAME}' does not exist."
      exit 1
    fi
    ;;
  *)
    usage
    exit 1
    ;;
esac
