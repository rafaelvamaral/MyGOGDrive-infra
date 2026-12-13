# AGENTS.md - Diretrizes Operacionais (MyGOGDrive-infra)

Este repositório gerencia exclusivamente a **camada compartilhada de cluster, rede de borda, observabilidade e automação** do ecossistema **MyGOGDrive** (local em `kind`, preparado para migração para **AWS EKS EC2** com **Datadog**).

## 1. Fronteira de Responsabilidade
- **Este repositório (`MyGOGDrive-infra`)**: configuração do cluster `kind`, Namespaces (`mygogdrive`, `datadog`, `ingress-nginx`), LocalStack local em cluster, Ingress unificado (`local` NGINX / `eks` AWS ALB), referência de `ExternalSecrets` (AWS Secrets Manager) e Helm values (`ingress-nginx`, `datadog`).
- **Repositórios de aplicação (`../MyGOGDrive`, `../MyGOGDrive-bff`, `../MyGOGDrive-Front`)**: cada aplicação mantém seu próprio `infra/Dockerfile` e `infra/k8s/{base,overlays/local,overlays/eks}`.

## 2. Regra Absoluta de Segredos
- **NUNCA** gravar `DD_API_KEY`, `JWT_SECRET`, `SESSION_SECRET` ou manifestos `Secret` preenchidos dentro do workspace Git.
- Localmente, os segredos vivem fora do Git em `~/.config/mygogdrive/secrets.env` (`chmod 600`) e são aplicados em memória via `scripts/secrets.sh`.
- Em produção (EKS EC2), os segredos são sincronizados do **AWS Secrets Manager** via *External Secrets Operator*.

## 3. Operação Local
```bash
make check       # Verifica pré-requisitos (docker/podman, kubectl, kind, helm) e portas 8000/4566
make up          # Pipeline completo: cluster -> namespaces -> secrets -> addons -> build-load -> deploy
make verify      # Smoke test E2E em http://localhost:8000 + S3 http://localhost:4566 + Datadog Agent
make down        # Remove o cluster kind local
```

## 4. Controle de Versão e Changelog
- Manter `changelog.md` na raiz registrando mudanças de infraestrutura.
- **Não** executar `git commit` nem `git push` sem solicitação explícita do usuário.
