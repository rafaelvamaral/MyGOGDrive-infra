#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"

action="${1:-up}"
configure_kind_provider
runtime="${CONTAINER_RUNTIME}"
echo "Usando provider kind: ${KIND_EXPERIMENTAL_PROVIDER:-docker} (runtime: ${runtime})"

case "${action}" in
  up)
    if kind get clusters 2>/dev/null | grep -qx "${CLUSTER_NAME}"; then
      echo "Cluster kind '${CLUSTER_NAME}' já existe. Garantindo contexto kubectl..."
    else
      echo "Criando cluster kind '${CLUSTER_NAME}' (1 control-plane + 1 worker)..."
      kind create cluster --name "${CLUSTER_NAME}" --config "${INFRA_ROOT}/kind/cluster-config.yaml"
    fi
    kubectl config use-context "kind-${CLUSTER_NAME}" >/dev/null
    kubectl cluster-info --context "kind-${CLUSTER_NAME}" >/dev/null
    echo "Cluster 'kind-${CLUSTER_NAME}' pronto."
    ;;
  down)
    if kind get clusters 2>/dev/null | grep -qx "${CLUSTER_NAME}"; then
      echo "Removendo cluster kind '${CLUSTER_NAME}'..."
      kind delete cluster --name "${CLUSTER_NAME}"
    else
      echo "Cluster kind '${CLUSTER_NAME}' não existe."
    fi
    ;;
  *)
    echo "Uso: $0 {up|down}"
    exit 1
    ;;
esac
