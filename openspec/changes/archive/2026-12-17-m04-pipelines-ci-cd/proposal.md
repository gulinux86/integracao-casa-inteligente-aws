## Why

O case exige build, testes, scan de imagem, `terraform plan` visível no pull request e deploy automatizado com rollback, com poucos passos manuais e sem chaves AWS de longa duração.

Requisitos do case cobertos: **RT03** (CI/CD) e a segurança de deploy (rolling com circuit breaker, smoke test e rollback).

## What Changes

- `ci.yml`: Maven com cache e resumo do JaCoCo, hadolint, gitleaks no diff, `trivy fs` e `trivy image` com SARIF, falha em CRITICAL.
- `infra-plan.yml`: lint e scans de IaC, `terraform plan` do dev com a role de plan via OIDC, comentário único atualizado no PR, artefato, Infracost opcional.
- `deploy.yml`: CI reutilizado, build e push (tag = SHA, digest registrado), plan, aprovação do environment `production`, apply do plan salvo, smoke test e rollback; `APPLY_ENABLED` como chave de segurança; concorrência por ambiente.
- `CODEOWNERS`, template de PR com checklist de segurança e custo, Dependabot (Actions, Maven, Docker, Terraform).
- Seção de CI/CD e checklist de configuração do GitHub em `docs/ARCHITECTURE.md`; ADRs 012 e 013.

## Capabilities

### New Capabilities
- `ci-pipeline`: quality gates do serviço e da imagem.
- `infra-plan-pipeline`: validação de IaC e plan publicado no PR.
- `deploy-pipeline`: entrega com aprovação, smoke test e rollback.
- `repo-governance`: CODEOWNERS, template de PR, Dependabot e pinagem de actions.

### Modified Capabilities
- Nenhuma.

## Impact

- **Custo**: nenhum recurso AWS novo. Com `APPLY_ENABLED=true`, o deploy cria/atualiza os recursos da Mudança 03. Minutos do GitHub Actions são gratuitos em repositório público e têm franquia em privado.
- **Rollback**: desligar `APPLY_ENABLED` interrompe qualquer apply; reverter o commit remove os workflows. Um deploy ruim é revertido automaticamente pelo próprio `deploy.yml`.
