#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"

configure_kind_provider
runtime="${CONTAINER_RUNTIME}"
if [[ -z "${runtime}" ]]; then
  echo "[ERRO] Runtime de container não encontrado."
  exit 1
fi

build_and_load() {
  local repo_dir="$1"
  local image_tag="$2"

  if [[ ! -d "${repo_dir}" ]]; then
    echo "[ERRO] Repositório irmão não encontrado: ${repo_dir}"
    exit 1
  fi

  echo ">>> Build ${image_tag} (${repo_dir}) usando ${runtime}..."
  "${runtime}" build -f "${repo_dir}/infra/Dockerfile" -t "${image_tag}" "${repo_dir}"

  echo ">>> Carregando ${image_tag} no cluster kind '${CLUSTER_NAME}'..."
  load_image_into_kind "${image_tag}"
}

build_and_load "${WORKSPACE_ROOT}/MyGOGDrive" "mygogdrive:local"
build_and_load "${WORKSPACE_ROOT}/MyGOGDrive-bff" "mygogdrive-bff:local"
build_and_load "${WORKSPACE_ROOT}/MyGOGDrive-Front" "mygogdrive-front:local"

echo "Todas as 3 imagens foram construídas e carregadas no kind."
