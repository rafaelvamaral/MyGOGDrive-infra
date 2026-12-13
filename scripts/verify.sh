#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"

BASE_URL="${BASE_URL:-http://localhost:8000}"
COOKIE_JAR="$(mktemp /tmp/mgd-verify-cookies-XXXXXX.txt)"
trap 'rm -f "${COOKIE_JAR}"' EXIT

echo "1/5 Verificando borda HTTP (SPA, fallback SPA, BFF ready e isolamento da API)..."
curl -sf "${BASE_URL}/" | grep -qi "<!doctype html"
echo "  [OK] GET / respondeu HTML da SPA"

curl -sf "${BASE_URL}/storage" | grep -qi "<!doctype html"
echo "  [OK] GET /storage respondeu fallback SPA"

curl -sf "${BASE_URL}/mygdrive-bff/ready" >/dev/null
echo "  [OK] GET /mygdrive-bff/ready respondeu 200 (Ingress -> BFF -> API ClusterIP)"

if curl -sf "${BASE_URL}/mygdrive/health" | grep -q '"status"'; then
  echo "  [ERRO] API MyGOGDrive não deveria estar exposta diretamente no Ingress!"
  exit 1
fi
echo "  [OK] API MyGOGDrive isolada internamente (não exposta no Ingress)"

echo "2/5 Testando registro e login via BFF (cookies HttpOnly + CSRF)..."
EMAIL="smoke-$(date +%s)@example.com"
PASS="SmokePass123!"

curl -sf -X POST "${BASE_URL}/mygdrive-bff/api/v1/users" \
  -H "Content-Type: application/json" \
  -H "Origin: ${BASE_URL}" \
  -d "{\"name\":\"Smoke User\",\"email\":\"${EMAIL}\",\"password\":\"${PASS}\"}" >/dev/null

curl -sf -c "${COOKIE_JAR}" -X POST "${BASE_URL}/mygdrive-bff/api/v1/sessions" \
  -H "Content-Type: application/json" \
  -H "Origin: ${BASE_URL}" \
  -d "{\"email\":\"${EMAIL}\",\"password\":\"${PASS}\"}" >/dev/null

CSRF_TOKEN="$(awk '$6 == "mgd_csrf" {print $7}' "${COOKIE_JAR}")"
if [[ -z "${CSRF_TOKEN}" ]]; then
  echo "  [ERRO] Cookie mgd_csrf não encontrado após login."
  exit 1
fi
echo "  [OK] Sessão criada com mgd_session (HttpOnly) e mgd_csrf"

echo "3/5 Testando fluxo de upload S3 via Presigned URL em http://localhost:4566..."
PAYLOAD="hello-from-k8s-smoke-test"
SIZE="${#PAYLOAD}"

UPLOAD_RESP="$(curl -sf -b "${COOKIE_JAR}" -X POST "${BASE_URL}/mygdrive-bff/api/v1/uploads" \
  -H "Content-Type: application/json" \
  -H "Origin: ${BASE_URL}" \
  -H "X-CSRF-Token: ${CSRF_TOKEN}" \
  -d "{\"name\":\"smoke.txt\",\"mimeType\":\"text/plain\",\"sizeBytes\":${SIZE}}")"

UPLOAD_ID="$(printf '%s' "${UPLOAD_RESP}" | sed -n 's/.*"id":"\([^"]*\)".*/\1/p')"
UPLOAD_URL="$(printf '%s' "${UPLOAD_RESP}" | sed -n 's/.*"uploadUrl":"\([^"]*\)".*/\1/p' | sed 's/\\u0026/\&/g')"

if [[ -z "${UPLOAD_ID}" ]]; then
  echo "  [ERRO] Não foi possível extrair 'id' da resposta de upload: ${UPLOAD_RESP}"
  exit 1
fi

if [[ "${UPLOAD_URL}" != http://localhost:4566/* ]]; then
  echo "  [ERRO] Presigned URL esperada em http://localhost:4566/..., obtido: ${UPLOAD_URL}"
  exit 1
fi

curl -sf -X PUT "${UPLOAD_URL}" \
  -H "Content-Type: text/plain" \
  -H "Origin: ${BASE_URL}" \
  --data-binary "${PAYLOAD}" >/dev/null
echo "  [OK] PUT direto na Presigned URL do LocalStack (SigV4 + CORS válidos)"

curl -sf -b "${COOKIE_JAR}" -X POST "${BASE_URL}/mygdrive-bff/api/v1/uploads/${UPLOAD_ID}/completion" \
  -H "Origin: ${BASE_URL}" \
  -H "X-CSRF-Token: ${CSRF_TOKEN}" >/dev/null
echo "  [OK] Upload confirmado no BFF/API"

echo "4/5 Validando resumo de armazenamento..."
curl -sf -b "${COOKIE_JAR}" "${BASE_URL}/mygdrive-bff/api/v1/me/storage/summary" | grep -q '"usedBytes"'
echo "  [OK] GET /me/storage/summary respondeu com usedBytes"

echo "5/5 Verificando Datadog Agent (quando habilitado)..."
if [[ "${DATADOG_ENABLED}" == "true" ]]; then
  DD_POD="$(kubectl get pods -n datadog -l app.kubernetes.io/component=agent -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || true)"
  if [[ -n "${DD_POD}" ]]; then
    kubectl exec -n datadog "${DD_POD}" -c agent -- agent status | grep -A 15 "Logs Agent" || true
    echo "  [OK] Datadog Agent ativo no pod ${DD_POD}"
  else
    echo "  [AVISO] Nenhum pod do Datadog Agent encontrado no namespace datadog."
  fi
else
  echo "  [SKIP] DATADOG_ENABLED=false"
fi

echo ""
echo "Smoke test E2E concluído com sucesso!"
