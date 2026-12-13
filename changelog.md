## [Unreleased] - 2026-12-13

### Added (Spec `0001-cluster-kubernetes-eks-e-datadog`)
- **Branch**: `feat/infra-k8s-eks-datadog` (a partir de `main`)
- **Árvore de branches**: `main` → `feat/infra-k8s-eks-datadog`.
- `docs/specs/0001-cluster-kubernetes-eks-e-datadog/0001-bootstrap-cluster-ingress-localstack-e-datadog.md`: especificação da camada compartilhada de cluster, segredos fora do Git, LocalStack em cluster, Ingress e Datadog Agent.
- `kind/cluster-config.yaml`: topologia `1 control-plane` + `1 worker` expondo `127.0.0.1:8000` (Ingress) e `127.0.0.1:4566` (LocalStack).
- `k8s/`: Namespaces (`mygogdrive`, `datadog`, `ingress-nginx`), LocalStack persistente (`PVC` + `ConfigMap` de init DynamoDB/S3/CORS), Ingress unificado Kustomize (`overlays/local` NGINX e `overlays/eks` AWS ALB) e templates de `ExternalSecrets` para AWS Secrets Manager.
- `helm/`: values versionados do `ingress-nginx` (local) e do `datadog/datadog` (`values-local.yaml` e `values-eks.yaml`) com ingestão real de logs JSON habilitada.
- `Makefile` e `scripts/`: automação idempotente com auto-detecção Podman rootless / Docker (incluindo tag `docker.io/library/...` no `podman save` para `kind load image-archive`), injeção de segredos em memória de `~/.config/mygogdrive/secrets.env` (`chmod 600`) e verificação E2E (`make verify`).
