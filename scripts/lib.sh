#!/usr/bin/env bash
set -euo pipefail

INFRA_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORKSPACE_ROOT="$(cd "${INFRA_ROOT}/.." && pwd)"
CLUSTER_NAME="${CLUSTER_NAME:-mygogdrive-local}"
DATADOG_ENABLED="${DATADOG_ENABLED:-true}"
SECRETS_FILE="${SECRETS_FILE:-${HOME}/.config/mygogdrive/secrets.env}"

detect_container_runtime() {
  if [[ -n "${CONTAINER_RUNTIME:-}" ]]; then
    echo "${CONTAINER_RUNTIME}"
    return
  fi

  if [[ "${DOCKER_HOST:-}" == *podman* ]] && command -v podman >/dev/null 2>&1; then
    echo "podman"
    return
  fi

  if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
    echo "docker"
    return
  fi

  if command -v podman >/dev/null 2>&1; then
    echo "podman"
    return
  fi

  echo ""
}

configure_kind_provider() {
  CONTAINER_RUNTIME="$(detect_container_runtime)"
  if [[ "${CONTAINER_RUNTIME}" == "podman" ]]; then
    export KIND_EXPERIMENTAL_PROVIDER="podman"
  fi
}

load_image_into_kind() {
  local image_tag="$1"
  configure_kind_provider
  local runtime="${CONTAINER_RUNTIME}"

  if [[ "${runtime}" == "podman" ]]; then
    local save_tag="${image_tag}"
    if [[ "${image_tag}" != */* ]]; then
      save_tag="docker.io/library/${image_tag}"
      podman tag "${image_tag}" "${save_tag}"
    fi
    local tmp_tar
    tmp_tar="$(mktemp /tmp/kind-img-XXXXXX.tar)"
    trap 'rm -f "${tmp_tar}"' RETURN
    podman save -o "${tmp_tar}" "${save_tag}"
    kind load image-archive "${tmp_tar}" --name "${CLUSTER_NAME}"
    rm -f "${tmp_tar}"
    trap - RETURN
  else
    kind load docker-image "${image_tag}" --name "${CLUSTER_NAME}"
  fi
}
