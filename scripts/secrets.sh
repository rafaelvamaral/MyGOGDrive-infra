#!/usr/bin/env bash
set -euo pipefail
set +x

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"

if [[ ! -f "${SECRETS_FILE}" ]]; then
  echo "[ERRO] Arquivo de segredos não encontrado: ${SECRETS_FILE}"
  echo ""
  echo "Crie o arquivo FORA do workspace Git com permissão 0600:"
  echo "  mkdir -p \"\$(dirname \"${SECRETS_FILE}\")\""
  echo "  cat <<'EOF' > \"${SECRETS_FILE}\""
  echo "  DD_API_KEY=<sua-datadog-api-key>"
  echo "  DD_SITE=datadoghq.com"
  echo "  JWT_SECRET=\$(openssl rand -hex 32)"
  echo "  SESSION_SECRET=\$(openssl rand -base64 32)"
  echo "  SESSION_SECRET_PREVIOUS="
  echo "  EOF"
  echo "  chmod 600 \"${SECRETS_FILE}\""
  exit 1
fi

perms="$(stat -c '%a' "${SECRETS_FILE}" 2>/dev/null || stat -f '%Lp' "${SECRETS_FILE}")"
if [[ "${perms}" != "600" && "${perms}" != "400" ]]; then
  echo "[ERRO] Permissão insegura (${perms}) em ${SECRETS_FILE}. Execute: chmod 600 \"${SECRETS_FILE}\""
  exit 1
fi

# Carrega apenas em memória nesta subshell (sem ecoar valores)
set -a
# shellcheck disable=SC1090
source "${SECRETS_FILE}"
set +a

JWT_SECRET="${JWT_SECRET:-}"
SESSION_SECRET="${SESSION_SECRET:-}"
SESSION_SECRET_PREVIOUS="${SESSION_SECRET_PREVIOUS:-}"
DD_API_KEY="${DD_API_KEY:-}"

if [[ -z "${JWT_SECRET}" ]]; then
  echo "[ERRO] JWT_SECRET não definido em ${SECRETS_FILE}."
  exit 1
fi

if [[ -z "${SESSION_SECRET}" ]]; then
  echo "[ERRO] SESSION_SECRET não definido em ${SECRETS_FILE} (32 bytes em base64)."
  exit 1
fi

echo "Aplicando Secret 'mygogdrive-secrets' em memória (namespace: mygogdrive)..."
kubectl create secret generic mygogdrive-secrets \
  --namespace mygogdrive \
  --from-literal="JWT_SECRET=${JWT_SECRET}" \
  --dry-run=client -o yaml | kubectl apply -f - >/dev/null

echo "Aplicando Secret 'mygogdrive-bff-secrets' em memória (namespace: mygogdrive)..."
kubectl create secret generic mygogdrive-bff-secrets \
  --namespace mygogdrive \
  --from-literal="SESSION_SECRET=${SESSION_SECRET}" \
  --from-literal="SESSION_SECRET_PREVIOUS=${SESSION_SECRET_PREVIOUS}" \
  --dry-run=client -o yaml | kubectl apply -f - >/dev/null

if [[ "${DATADOG_ENABLED}" == "true" ]]; then
  if [[ -z "${DD_API_KEY}" ]]; then
    echo "[ERRO] DATADOG_ENABLED=true, mas DD_API_KEY está vazia em ${SECRETS_FILE}."
    echo "       Preencha DD_API_KEY ou execute com DATADOG_ENABLED=false."
    exit 1
  fi
  echo "Aplicando Secret 'datadog-secret' em memória (namespace: datadog)..."
  kubectl create secret generic datadog-secret \
    --namespace datadog \
    --from-literal="api-key=${DD_API_KEY}" \
    --dry-run=client -o yaml | kubectl apply -f - >/dev/null
else
  echo "DATADOG_ENABLED=false: pulando criação de 'datadog-secret'."
fi

echo "Secrets aplicados com sucesso (nenhum YAML gravado em disco)."
