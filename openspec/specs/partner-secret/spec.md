# partner-secret Specification

## Purpose
TBD - created by archiving change m03-iac-plataforma-aws. Update Purpose after archive.
## Requirements
### Requirement: Segredo sem valor no Terraform
O módulo `secrets` DEVE (SHALL) criar `aws_secretsmanager_secret` sem nenhum `aws_secretsmanager_secret_version`, expor só ARNs, ter CMK opcional por `use_customer_managed_kms` e janela de recuperação por variável.

#### Scenario: Plan e state
- **WHEN** alguém roda `terraform plan` ou lê o state
- **THEN** nenhum valor de token aparece

### Requirement: Procedimento de troca documentado
`docs/token-rotation.md` DEVE (SHALL) descrever obter o token no portal, gravar com `put-secret-value` lendo de `/dev/stdin`, validar com uma requisição e explicar por que não precisa de deploy.

#### Scenario: Token expirado
- **WHEN** o operador grava o token novo
- **THEN** o serviço volta a responder 200 sem deploy, em no máximo um TTL ou na hora pela releitura após 401

