# Alvos de qualidade. Nenhum alvo roda terraform apply/destroy nem precisa de credenciais AWS.
# Ferramentas ausentes na máquina rodam via Docker com as mesmas versões do CI.
SHELL := /bin/bash
.DEFAULT_GOAL := help

PWD_ABS     := $(shell pwd)
TF_DIRS     := infra/bootstrap infra/foundation infra/workload
DOCKER_RUN  := docker run --rm -v $(PWD_ABS):/work -w /work
CHECKOV     ?= $(if $(shell command -v checkov),checkov,$(DOCKER_RUN) bridgecrew/checkov:latest)
ACTIONLINT  ?= $(if $(shell command -v actionlint),actionlint,$(DOCKER_RUN) rhysd/actionlint:latest)
GITLEAKS    ?= $(if $(shell command -v gitleaks),gitleaks,$(DOCKER_RUN) zricethezav/gitleaks:latest)
HADOLINT    ?= $(if $(shell command -v hadolint),hadolint,docker run --rm -i hadolint/hadolint:latest-debian hadolint)
MVN         ?= $(if $(shell command -v mvn),mvn,docker run --rm -v $(PWD_ABS)/service:/work -v $(HOME)/.m2:/root/.m2 -v /var/run/docker.sock:/var/run/docker.sock -w /work maven:3.9-eclipse-temurin-21 mvn)
PANDOC      ?= $(DOCKER_RUN) pandoc/extra:latest
IMAGE       ?= casa-inteligente-service:local

.PHONY: help fmt fmt-check validate contract lint test build image scan scan-iac scan-image scan-secrets local-up local-down docs-pdf docs-check check

help: ## Lista os alvos
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-14s %s\n", $$1, $$2}'

fmt: ## Formata o Terraform
	terraform fmt -recursive infra

fmt-check: ## Confere a formatação do Terraform
	terraform fmt -check -recursive infra

validate: ## terraform init -backend=false + validate em cada raiz
	@for d in $(TF_DIRS); do echo "== $$d"; terraform -chdir=$$d init -backend=false -input=false >/dev/null && terraform -chdir=$$d validate || exit 1; done

contract: ## Contrato foundation -> workload (saídas usadas x declaradas)
	./scripts/check-layer-contract.sh

lint: ## tflint, actionlint e hadolint
	tflint --init >/dev/null
	tflint --recursive --config $(PWD_ABS)/.tflint.hcl
	$(ACTIONLINT)
	$(HADOLINT) < service/Dockerfile

test: ## Build e testes do serviço (Maven) + metric filters contra os logs dos testes
	$(MVN) -B verify
	python3 scripts/check_metric_filters.py

image: ## Build da imagem do serviço
	docker build --build-arg GIT_SHA=$$(git rev-parse --short HEAD 2>/dev/null || echo local) -t $(IMAGE) service

scan-iac: ## checkov + trivy config
	$(CHECKOV) -d infra --framework terraform --quiet --compact
	trivy config --exit-code 1 --severity CRITICAL,HIGH --skip-dirs '**/.terraform' --ignorefile .trivyignore.yaml .

scan-image: image ## trivy image (falha em CRITICAL)
	trivy image --ignorefile .trivyignore.yaml --show-suppressed --severity HIGH,CRITICAL --exit-code 0 $(IMAGE)
	trivy image --ignorefile .trivyignore.yaml --severity CRITICAL --exit-code 1 $(IMAGE)

scan-secrets: ## gitleaks no repositório
	$(GITLEAKS) detect --source /work --no-banner --redact

scan: scan-iac scan-secrets scan-image ## Todos os scans

local-up: ## Sobe serviço + WireMock (docker compose)
	docker compose up -d --build

local-down: ## Derruba o ambiente local
	docker compose down -v

docs-check: ## Links e âncoras dos .md, âncoras do runbook nos alarmes, marcadores de pendência
	python3 scripts/check_docs.py

# Requer só Docker: a imagem pandoc/extra traz pandoc e XeLaTeX (fonte Latin Modern).
# O PDF é o resumo pedido no enunciado (diagrama, decisões, subir e destruir); o detalhe fica
# nos documentos do repositório, citados no fim do resumo.
docs-pdf: ## Gera dist/arquitetura-e-operacao.pdf (resumo) com pandoc (Docker)
	mkdir -p dist
	$(PANDOC) --resource-path=docs -o dist/arquitetura-e-operacao.pdf -V geometry:margin=2cm -V lang=pt-BR --pdf-engine=xelatex \
	  docs/arquitetura-e-operacao.md

check: fmt-check validate contract lint test scan-iac docs-check ## Tudo que o CI roda, local
