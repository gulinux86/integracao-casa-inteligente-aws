# Progresso

## Mudança 01: base do repositório e state (`m01-base-do-repo-e-estado`)

- **Feito**: estrutura de pastas, `Makefile`, `.gitignore`, `.editorconfig`, `.pre-commit-config.yaml`, `.tflint.hcl`; `infra/bootstrap` com bucket de state endurecido, provedor OIDC opcional, role de plan (ReadOnlyAccess + Deny explícito de segredos), role de deploy limitada por prefixo e tags, permissions boundary obrigatório para roles dos ambientes; ADRs 001 a 004.
- **Verificado**: `terraform -chdir=infra/bootstrap init -backend=false && terraform -chdir=infra/bootstrap validate` (ok), `terraform fmt -check -recursive infra` (ok), `tflint --chdir=infra/bootstrap` (0 achados), `checkov -d infra/bootstrap` (104 passaram, 0 falharam, 3 suprimidos com justificativa).
- **Falta (usuário)**: `terraform -chdir=infra/bootstrap init && terraform -chdir=infra/bootstrap apply` com credenciais de administrador.
