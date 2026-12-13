#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"

echo "1/3 Instalando/atualizando ingress-nginx via Helm..."
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx >/dev/null 2>&1 || true
helm repo update ingress-nginx >/dev/null
helm upgrade --install ingress-nginx ingress-nginx/ingress-nginx \
  --namespace ingress-nginx \
  --values "${INFRA_ROOT}/helm/ingress-nginx/values-local.yaml" \
  --wait --timeout 180s

echo "2/3 Aplicando LocalStack persistente no namespace mygogdrive..."
kubectl apply -k "${INFRA_ROOT}/k8s/localstack"
kubectl rollout status deployment/localstack -n mygogdrive --timeout=180s

if [[ "${DATADOG_ENABLED}" == "true" ]]; then
  DD_SITE_VALUE="datadoghq.com"
  if [[ -f "${SECRETS_FILE}" ]]; then
    # Lê apenas DD_SITE (não sensível) sem vazar chaves
    site_from_file="$(grep -E '^DD_SITE=' "${SECRETS_FILE}" | tail -n 1 | cut -d'=' -f2- | tr -d '"' | tr -d "'" || true)"
    if [[ -n "${site_from_file}" ]]; then
      DD_SITE_VALUE="${site_from_file}"
    fi
  fi

  echo "3/3 Instalando/atualizando Datadog Agent via Helm (site: ${DD_SITE_VALUE})..."
  helm repo add datadog https://helm.datadoghq.com >/dev/null 2>&1 || true
  helm repo update datadog >/dev/null
  helm upgrade --install datadog datadog/datadog \
    --namespace datadog \
    --values "${INFRA_ROOT}/helm/datadog/values-local.yaml" \
    --set "datadog.site=${DD_SITE_VALUE}" \
    --wait --timeout 240s
else
  echo "3/3 DATADOG_ENABLED=false: pulando instalação do Datadog Agent."
fi

echo "Addons instalados e saudáveis."
