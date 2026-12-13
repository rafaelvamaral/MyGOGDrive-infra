#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"

missing=0

check_bin() {
  local bin="$1"
  local hint="$2"
  if ! command -v "${bin}" >/dev/null 2>&1; then
    echo "[ERRO] Binário '${bin}' não encontrado no PATH."
    echo "       Instalação: ${hint}"
    missing=1
  else
    echo "[OK] ${bin}: $(command -v "${bin}")"
  fi
}

runtime="$(detect_container_runtime)"
if [[ -z "${runtime}" ]]; then
  echo "[ERRO] Nenhum runtime de container (docker ou podman) disponível."
  missing=1
else
  echo "[OK] Runtime de container detectado: ${runtime}"
fi

check_bin "kubectl" "https://kubernetes.io/docs/tasks/tools/"
check_bin "kind" "curl -Lo ./kind https://kind.sigs.k8s.io/dl/latest/kind-linux-amd64 && chmod +x ./kind && sudo mv ./kind /usr/local/bin/kind"
check_bin "helm" "curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash"

if command -v ss >/dev/null 2>&1; then
  for port in 8000 4566; do
    if ss -tln | awk '{print $4}' | grep -Eq "(:|\\])${port}$"; then
      echo "[AVISO] Porta ${port} já está em uso no host."
      if [[ "${port}" == "4566" ]]; then
        echo "        Se o LocalStack do sandbox/docker-compose estiver ativo, pare-o antes de criar o cluster:"
        echo "        docker compose -f ../MyGOGDrive/sandbox/docker-compose.yml down"
      fi
    else
      echo "[OK] Porta ${port} livre no host."
    fi
  done
fi

if [[ "${missing}" -ne 0 ]]; then
  echo ""
  echo "Instale os pré-requisitos ausentes acima e execute 'make check' novamente."
  exit 1
fi

echo "Todos os pré-requisitos básicos estão prontos."
