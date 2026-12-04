#!/usr/bin/env bash
set -euo pipefail

CONTEXT="kind-rca"
NAMESPACE="monitoring"
RELEASE="kps"
REPO_NAME="prometheus-community"
REPO_URL="https://prometheus-community.github.io/helm-charts"
CHART_VERSION="94.4.2"
VALUES_FILE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/deploy/helm/prometheus-values.yaml"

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

VERSION_ARGS=()
if [[ -n "${CHART_VERSION}" ]]; then
  VERSION_ARGS=(--version "${CHART_VERSION}")
fi

helm repo add "${REPO_NAME}" "${REPO_URL}" --force-update
retry helm repo update "${REPO_NAME}"

retry helm upgrade --install "${RELEASE}" "${REPO_NAME}/kube-prometheus-stack" \
  ${VERSION_ARGS[@]+"${VERSION_ARGS[@]}"} \
  --kube-context "${CONTEXT}" \
  --namespace "${NAMESPACE}" \
  --create-namespace \
  --values "${VALUES_FILE}" \
  --wait \
  --timeout 300s

echo "Prometheus deployed in namespace '${NAMESPACE}'."
echo "Port-forward with: kubectl --context ${CONTEXT} -n ${NAMESPACE} port-forward svc/kps-prometheus 9090:9090"
