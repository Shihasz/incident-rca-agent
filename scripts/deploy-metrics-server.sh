#!/usr/bin/env bash
set -euo pipefail

CONTEXT="kind-rca"
NAMESPACE="kube-system"
RELEASE="metrics-server"
REPO_NAME="metrics-server"
REPO_URL="https://kubernetes-sigs.github.io/metrics-server/"
CHART_VERSION="3.14.0"
VALUES_FILE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/deploy/helm/metrics-server-values.yaml"

retry() {
  local attempts=3
  local delay=10
  local i
  for ((i = 1; i <= attempts; i++)); do
    if "$@"; then
      return 0
    fi
    if ((i < attempts)); then
      echo "Attempt ${i}/${attempts} failed. Retrying in ${delay}s..." >&2
      sleep "${delay}"
    fi
  done
  echo "Command failed after ${attempts} attempts: $*" >&2
  return 1
}

if ! kubectl config get-contexts -o name | grep -qx "${CONTEXT}"; then
  echo "Context '${CONTEXT}' not found. Run ./scripts/cluster.sh up first." >&2
  exit 1
fi

helm repo add "${REPO_NAME}" "${REPO_URL}" --force-update
retry helm repo update "${REPO_NAME}"

retry helm upgrade --install "${RELEASE}" "${REPO_NAME}/metrics-server" \
  --version "${CHART_VERSION}" \
  --kube-context "${CONTEXT}" \
  --namespace "${NAMESPACE}" \
  --values "${VALUES_FILE}" \
  --wait \
  --timeout 180s

echo "metrics-server deployed. It can take up to a minute before 'kubectl top' returns data."
