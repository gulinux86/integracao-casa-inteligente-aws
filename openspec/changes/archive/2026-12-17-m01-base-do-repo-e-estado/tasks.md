## 1. Base do repositório

- [x] 1.1 Criar a estrutura de pastas, `.gitignore`, `.editorconfig` e `README.md` mínimo. Verificação: `git check-ignore infra/bootstrap/terraform.tfstate .env infra/envs/dev/secrets.tfvars`
- [x] 1.2 Criar o `Makefile` com `fmt`, `validate`, `lint`, `test`, `scan`, `docs-pdf`, `local-up`. Verificação: `make help`
- [x] 1.3 Criar `.pre-commit-config.yaml` (terraform fmt, gitleaks, trivy config) e `.tflint.hcl` com versões fixadas. Verificação: `tflint --init`

## 2. Camada bootstrap

- [x] 2.1 Bucket de state endurecido (versionamento, SSE-KMS, public access block, TLS only, lifecycle, `prevent_destroy`). Verificação: `terraform -chdir=infra/bootstrap validate`
- [x] 2.2 Provedor OIDC opcional e role de plan com Deny explícito. Verificação: `terraform -chdir=infra/bootstrap validate`
- [x] 2.3 Role de deploy com escopo por prefixo e tags. Verificação: `terraform -chdir=infra/bootstrap validate`
- [x] 2.4 Outputs sem segredos e `terraform.tfvars`. Verificação: `terraform -chdir=infra/bootstrap init -backend=false && terraform -chdir=infra/bootstrap validate && tflint --chdir=infra/bootstrap && checkov -d infra/bootstrap`

## 3. Documentação

- [x] 3.1 ADRs 001 a 004 e índice em `docs/adr/README.md`. Verificação: `ls docs/adr`
- [x] 3.2 `docs/progress.md` e `docs/open-questions.md`. Verificação: `grep -c "Mudança 01" docs/progress.md`
