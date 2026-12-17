## 1. Bootstrap

- [x] 1.1 Dividir a política de deploy em `compute` e `support`
- [x] 1.2 Trust da role de deploy em `environment:dev` e `environment:prod`; role de plan também em `ref:refs/heads/main`
- [x] 1.3 Aplicar o bootstrap e conferir as políticas anexadas e o trust

## 2. Workflows

- [x] 2.1 `_terraform-validate.yml` e `_security-scan.yml` reutilizáveis
- [x] 2.2 `terraform-plan.yml`, `security-scan.yml` e `lint.yml`
- [x] 2.3 `terraform-deploy.yml` com gates, job único por environment, smoke test e rollback
- [x] 2.4 `ci.yml` com `upload-sarif`; remover `deploy.yml` e `infra-plan.yml`
- [x] 2.5 `backend.hcl` por ambiente sem o bucket; bucket por secret

## 3. GitHub

- [x] 3.1 Secrets `AWS_PLAN_ROLE_ARN`, `AWS_DEPLOY_ROLE_ARN`, `TF_STATE_BUCKET`; variável `CODE_SCANNING_ENABLED`
- [x] 3.2 Environments `dev` e `prod` restritos à `main`; `prod` com revisor obrigatório
- [x] 3.3 Proteção da `main`

## 4. Verificação e documentação

- [x] 4.1 actionlint, fmt, validate, plan real do dev com o backend novo
- [x] 4.2 Atualizar ARCHITECTURE, README, ADRs, runbook, notas e progresso
