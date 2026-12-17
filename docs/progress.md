# Progresso

## Mudança 01: base do repositório e state (`m01-base-do-repo-e-estado`)

- **Feito**: estrutura de pastas, `Makefile`, `.gitignore`, `.editorconfig`, `.pre-commit-config.yaml`, `.tflint.hcl`; `infra/bootstrap` com bucket de state endurecido, provedor OIDC opcional, role de plan (ReadOnlyAccess + Deny explícito de segredos), role de deploy limitada por prefixo e tags, permissions boundary obrigatório para roles dos ambientes; ADRs 001 a 004.
- **Verificado**: `terraform -chdir=infra/bootstrap init -backend=false && terraform -chdir=infra/bootstrap validate` (ok), `terraform fmt -check -recursive infra` (ok), `tflint --chdir=infra/bootstrap` (0 achados), `checkov -d infra/bootstrap` (104 passaram, 0 falharam, 3 suprimidos com justificativa).
- **Falta (usuário)**: `terraform -chdir=infra/bootstrap init && terraform -chdir=infra/bootstrap apply` com credenciais de administrador.

## Mudança 02: serviço do parceiro (`m02-servico-parceiro`)

- **Feito**: serviço Spring Boot 4.0.11 com `/dispositivos` e `/health`, token do Secrets Manager com cache e renovação após 401, Resilience4j (retry exponencial com jitter, circuit breaker), problem details, logs JSON com mascaramento, Dockerfile distroless não-root, compose com WireMock e 5 cenários; ADRs 005 e 006.
- **Verificado**:
  - `mvn -B verify` (no contêiner `maven:3.9-eclipse-temurin-21`): 26 testes, 0 falhas; JaCoCo 90,9% de linhas (mínimo 70%).
  - `docker build -t svc:test service`: 220 MB, usuário `65532:65532`.
  - `trivy image --severity CRITICAL,HIGH svc:test`: 0 CRITICAL, 2 HIGH sem correção (`libexpat1`, `libuuid1`).
  - `hadolint`: sem achados.
  - `docker compose up -d` (com `SERVICE_PORT=18080`, porque a 8080 estava ocupada na máquina): `/health` → 200 `{"status":"UP"}`; `/dispositivos` → 200 com o corpo do stub; cenário 500 → 503 `application/problem+json` com `Retry-After: 30`; contêiner com `ReadonlyRootfs=true`, `CapDrop=[ALL]`; token falso ausente dos logs.
- **Falta (usuário)**: smoke test único contra a API real depois do deploy, para confirmar os itens 3 a 6 de `docs/open-questions.md`.

## Mudança 03: IaC da plataforma AWS (`m03-iac-plataforma-aws`)

- **Feito**: módulos `network`, `ecr`, `alb`, `ecs-service`, `secrets` (com README); raízes `envs/dev` (1 NAT, 1–2 tasks) e `envs/prod` (NAT por AZ, 2–6 tasks) com backend S3 `use_lockfile`; segredo sem versão no Terraform; execution role e task role separadas com permissions boundary; `docs/token-rotation.md`, `docs/checkov-findings.md`, `.trivyignore.yaml`; ADRs 007 a 011. Política de deploy do bootstrap sem `s3:*`.
- **Verificado**:
  - `terraform init -backend=false && terraform validate` em `envs/dev`, `envs/prod` e nos 5 módulos: ok.
  - `terraform fmt -check -recursive infra`: ok.
  - `tflint --recursive` (ruleset AWS 0.50.0): 0 achados.
  - `checkov -d infra --framework terraform`: 275 aprovados, 0 reprovados, 46 suprimidos com justificativa.
  - `trivy config --severity CRITICAL,HIGH --ignorefile .trivyignore.yaml .`: 0 achados.
- **Falta (usuário)**: `init` com `-backend-config`, `apply -target=module.ecr`, push da primeira imagem, `apply` completo do dev e gravação do token (`docs/ARCHITECTURE.md` e `docs/token-rotation.md`).

## Mudança 04: pipelines de CI/CD (`m04-pipelines-ci-cd`)

- **Feito**: `ci.yml`, `infra-plan.yml`, `deploy.yml`; `CODEOWNERS`, template de PR, Dependabot (Actions, Maven, Docker, Terraform); seção de CI/CD em `docs/ARCHITECTURE.md` com variáveis, checklist do GitHub e evidências; ADRs 012 e 013.
- **Verificado**:
  - `actionlint` 1.7.12 (com shellcheck): 0 achados.
  - Todas as actions de terceiros fixadas por SHA de 40 caracteres (`grep`); scanners por imagem fixada por digest.
  - Referências a segredos/variáveis: só `AWS_REGION`, `AWS_PLAN_ROLE_ARN`, `AWS_DEPLOY_ROLE_ARN`, `TF_STATE_BUCKET`, `APPLY_ENABLED` (variáveis) e `INFRACOST_API_KEY` (segredo opcional), todas documentadas.
  - Nenhuma chave AWS nos workflows (`grep aws-access-key-id|AWS_SECRET_ACCESS_KEY`).
- **Só uma execução real prova**: comentário do plan no PR, aprovação do environment, smoke test e rollback (lista de evidências em `docs/ARCHITECTURE.md`).
- **Falta (usuário)**: criar o repositório no GitHub, configurar variáveis e o checklist, capturar as evidências.
