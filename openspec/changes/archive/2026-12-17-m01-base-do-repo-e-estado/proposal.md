## Why

O case precisa de uma base reprodutível antes de qualquer código: estrutura de repositório, ferramentas de qualidade e um lugar seguro para o state do Terraform. Sem state remoto com lock e sem roles OIDC, nenhum pipeline (RT03) consegue rodar `plan`/`apply` sem chaves de longa duração.

Requisitos do case cobertos: **RT02** (state do Terraform), **RT03** (OIDC para o CI/CD), **RT04** (criptografia KMS do state).

## What Changes

- Estrutura de pastas alvo, `Makefile`, `.gitignore`, `.editorconfig`, `.pre-commit-config.yaml` (terraform fmt, gitleaks, trivy config), `.tflint.hcl`.
- Camada `infra/bootstrap` com state local: bucket S3 de state (versionado, SSE-KMS, sem acesso público, só TLS, lifecycle de versões antigas), provedor OIDC do GitHub (opcional, pode reutilizar um existente), role `plan` (somente leitura, só pull requests) e role `deploy` (só `main` ou environment `production`, permissões limitadas por prefixo de nome e tags).
- Outputs: ARNs das roles, nome do bucket, região.
- ADRs iniciais: 001 stack, 002 ECS Fargate vs EKS, 003 região, 004 layout do state, mais o índice.
- `docs/progress.md` e `docs/open-questions.md` iniciados.

## Capabilities

### New Capabilities
- `repo-tooling`: estrutura do repositório, Makefile, ignores e hooks de pre-commit.
- `terraform-state`: bucket de state remoto com lock nativo, criado pela camada bootstrap.
- `github-oidc-roles`: roles IAM federadas pelo OIDC do GitHub para plan e deploy.

### Modified Capabilities
- Nenhuma.

## Impact

- Novos diretórios: `infra/bootstrap`, `docs/adr`, `docs`.
- **Custo**: bucket S3 de state (centavos por mês: poucos KB armazenados e poucas requisições); SSE-KMS com a chave gerenciada `aws/s3` não tem custo de chave, só requisições KMS (reduzidas por `bucket_key_enabled`). Opcional `use_customer_managed_kms = true` cria uma CMK (US$ 1/mês por chave, estimativa). Roles IAM e provedor OIDC não têm custo.
- **Rollback**: a camada bootstrap tem state local; para desfazer, esvazie o bucket (inclusive versões) e rode `terraform destroy` em `infra/bootstrap` (comando do usuário). O `prevent_destroy` do bucket precisa ser removido conscientemente antes. Nada desta mudança afeta recursos fora do prefixo do projeto.
