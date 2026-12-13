#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"

echo "Aplicando overlay local de MyGOGDrive..."
kubectl apply -k "${WORKSPACE_ROOT}/MyGOGDrive/infra/k8s/overlays/local"

echo "Aplicando overlay local de MyGOGDrive-bff..."
kubectl apply -k "${WORKSPACE_ROOT}/MyGOGDrive-bff/infra/k8s/overlays/local"

echo "Aplicando overlay local de MyGOGDrive-Front..."
kubectl apply -k "${WORKSPACE_ROOT}/MyGOGDrive-Front/infra/k8s/overlays/local"

echo "Aplicando Ingress unificado (overlay local)..."
kubectl apply -k "${INFRA_ROOT}/k8s/ingress/overlays/local"

echo "Aguardando rollout dos 3 serviços..."
kubectl rollout status deployment/mygogdrive -n mygogdrive --timeout=120s
kubectl rollout status deployment/mygogdrive-bff -n mygogdrive --timeout=120s
kubectl rollout status deployment/mygogdrive-front -n mygogdrive --timeout=120s

echo ""
echo "Ambiente pronto!"
echo "  App / BFF (Ingress): http://localhost:8000"
echo "  LocalStack S3:       http://localhost:4566"
