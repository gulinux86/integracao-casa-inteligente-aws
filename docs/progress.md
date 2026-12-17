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
