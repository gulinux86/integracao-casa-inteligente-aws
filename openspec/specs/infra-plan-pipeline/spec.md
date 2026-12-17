# infra-plan-pipeline Specification

## Purpose
TBD - created by archiving change m04-pipelines-ci-cd. Update Purpose after archive.
## Requirements
### Requirement: Validação de IaC no PR
O `infra-plan.yml` DEVE (SHALL) rodar em PRs que alterem `infra/**`: `terraform fmt -check`, `validate` das três raízes, `tflint`, `checkov` e `trivy config`.

#### Scenario: Código mal formatado
- **WHEN** um arquivo `.tf` não está formatado
- **THEN** o job estático falha

### Requirement: Plan visível no PR
O workflow DEVE (SHALL) assumir a role de plan por OIDC, rodar `terraform plan -out` do dev, publicar o plan em um único comentário do PR (atualizado a cada push) e enviar o plan como artefato.

#### Scenario: Segundo push no PR
- **WHEN** o autor faz outro push
- **THEN** o mesmo comentário é atualizado em vez de criar outro

#### Scenario: Role não configurada
- **WHEN** `AWS_PLAN_ROLE_ARN` não está definida
- **THEN** o job de plan é pulado sem erro

### Requirement: Custo no PR opcional
Com `INFRACOST_API_KEY` configurada, o workflow DEVE (SHALL) comentar a diferença de custo; sem ela, pular sem erro.

#### Scenario: Sem chave do Infracost
- **WHEN** o segredo não existe
- **THEN** o job registra no resumo que a estimativa foi pulada e termina com sucesso

