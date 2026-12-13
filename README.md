# MyGOGDrive-infra

Camada compartilhada de infraestrutura Kubernetes para o ecossistema **MyGOGDrive** (`MyGOGDrive`, `MyGOGDrive-bff` e `MyGOGDrive-Front`), executável 100% localmente em **kind** (compatível com **Podman rootless** e **Docker**) e estruturada para **AWS EKS EC2** com ingestão centralizada de logs no **Datadog**.

## Pré-requisitos Locais

- `docker` ou `podman` (detecção automática via `DOCKER_HOST` / runtime ativo)
- `kubectl` (com suporte nativo a Kustomize `kubectl apply -k`)
- `kind` ([instalação oficial](https://kind.sigs.k8s.io/docs/user/quick-start/#installation))
- `helm` v3 ([instalação oficial](https://helm.sh/docs/intro/install/))

## 1. Configurar Segredos Fora do Git

Crie o arquivo `~/.config/mygogdrive/secrets.env` **fora** da árvore de repositórios Git com permissão restrita `0600`:

```bash
mkdir -p ~/.config/mygogdrive
cat <<'EOF' > ~/.config/mygogdrive/secrets.env
DD_API_KEY=<sua-datadog-api-key>
DD_SITE=datadoghq.com
JWT_SECRET=super-secret-local-jwt-key-change-me-32bytes
SESSION_SECRET=MDEyMzQ1Njc4OWFiY2RlZjAxMjM0NTY3ODlhYmNkZWY=
SESSION_SECRET_PREVIOUS=
EOF
chmod 600 ~/.config/mygogdrive/secrets.env
```

> **Dica**: `SESSION_SECRET` deve ser exatamente 32 bytes em base64 (ex.: `openssl rand -base64 32`).

## 2. Subir Todo o Ambiente Local

```bash
make up
```

O ambiente ficará disponível em:
- **Aplicação Web + BFF (Ingress único)**: `http://localhost:8000`
- **LocalStack S3 (Presigned URLs)**: `http://localhost:4566`

Para subir sem o Datadog Agent (ex.: economizar cota quando não estiver testando observabilidade):

```bash
DATADOG_ENABLED=false make up
```

## 3. Validar Ponta a Ponta & Logs no Datadog

```bash
make verify
```

No **Datadog Log Explorer**, filtre por:
- `env:local service:(mygogdrive OR mygogdrive-bff OR mygogdrive-front)`
- Para correlacionar uma requisição entre BFF e API: `@request_id:<id>`

## 4. Comandos Principais

| Alvo | Descrição |
|---|---|
| `make check` | Valida binários (`docker`/`podman`, `kubectl`, `kind`, `helm`) e disponibilidade das portas `8000` e `4566` |
| `make cluster` | Cria o cluster `kind` `mygogdrive-local` (`1 control-plane` + `1 worker`) |
| `make namespaces` | Aplica os namespaces `mygogdrive`, `datadog` e `ingress-nginx` |
| `make secrets` | Lê `~/.config/mygogdrive/secrets.env` e cria os `Secrets` K8s em memória |
| `make addons` | Instala `ingress-nginx` (Helm), `localstack` (Kustomize + PVC) e `datadog` (Helm) |
| `make build-load` | Constrói e carrega no `kind` as imagens de `../MyGOGDrive`, `../MyGOGDrive-bff` e `../MyGOGDrive-Front` |
| `make deploy` | Aplica os overlays `local` das 3 apps e do Ingress unificado |
| `make status` | Exibe pods, services e ingress de todos os namespaces |
| `make verify` | Executa smoke test E2E (SPA, BFF, upload S3 presigned, isolamento da API e Datadog Agent) |
| `make down` | Remove o cluster `kind` local |
