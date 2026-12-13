SHELL := /usr/bin/env bash
.DEFAULT_GOAL := help

CLUSTER_NAME ?= mygogdrive-local
DATADOG_ENABLED ?= true
SECRETS_FILE ?= $(HOME)/.config/mygogdrive/secrets.env

export CLUSTER_NAME DATADOG_ENABLED SECRETS_FILE

.PHONY: help check cluster namespaces secrets addons build-load deploy up status verify down

help: ## Mostra os comandos disponíveis
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2}'

check: ## Verifica pré-requisitos (runtime, kubectl, kind, helm) e portas 8000/4566
	@./scripts/check.sh

cluster: ## Cria o cluster kind local (1 control-plane + 1 worker)
	@./scripts/cluster.sh up

namespaces: ## Aplica os namespaces mygogdrive, datadog e ingress-nginx
	@kubectl apply -f k8s/namespaces.yaml

secrets: ## Injeta secrets em memória a partir de ~/.config/mygogdrive/secrets.env
	@./scripts/secrets.sh

addons: ## Instala ingress-nginx (Helm), LocalStack (PVC) e Datadog Agent (Helm)
	@./scripts/addons.sh

build-load: ## Faz build das imagens dos 3 apps irmãos e carrega no kind
	@./scripts/build-load.sh

deploy: ## Aplica overlays locais dos 3 apps e Ingress unificado
	@./scripts/deploy.sh

up: check cluster namespaces secrets addons build-load deploy ## Sobe todo o ambiente Kubernetes local

status: ## Mostra estado dos pods, services e ingress nos namespaces do projeto
	@kubectl get pods,svc,ingress -n mygogdrive
	@kubectl get pods -n datadog
	@kubectl get pods,svc -n ingress-nginx

verify: ## Executa smoke test E2E (SPA, BFF, Presigned S3 e Datadog Agent)
	@./scripts/verify.sh

down: ## Remove o cluster kind local
	@./scripts/cluster.sh down
