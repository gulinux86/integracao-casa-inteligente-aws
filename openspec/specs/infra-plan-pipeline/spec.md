# infra-plan-pipeline Specification

## Purpose
Validação de IaC em workflows reutilizáveis e `terraform plan` somente leitura no pull request e sob demanda.
## Requirements
### Requirement: Validação de IaC no PR
O `_terraform-validate.yml` DEVE (SHALL) rodar sem credencial `terraform fmt -check`, `init -backend=false`, `validate` e `tflint` em cada raiz recebida, e o `_security-scan.yml` DEVE rodar `trivy config` e `checkov` como gate. Os dois DEVEM ser chamados tanto em pull requests quanto no `terraform-deploy.yml`.

#### Scenario: Código mal formatado
- **WHEN** um arquivo `.tf` não está formatado
- **THEN** o job de validação falha antes de qualquer role ser assumida

### Requirement: Plan visível no PR
O `terraform-plan.yml` DEVE (SHALL) assumir a role de plan por OIDC, sem declarar environment, rodar `terraform plan -lock=false` do dev em pull requests (ou do ambiente escolhido em `workflow_dispatch`) usando a tag da imagem em execução, e publicar o plan em um único comentário do PR, atualizado a cada push.

#### Scenario: Segundo push no PR
- **WHEN** o autor faz outro push
- **THEN** o mesmo comentário é atualizado em vez de criar outro

#### Scenario: PR de fork
- **WHEN** o pull request vem de um fork
- **THEN** o job de plan é pulado, porque o fork não recebe token OIDC

### Requirement: Custo no PR opcional
Com `INFRACOST_API_KEY` configurada, o workflow DEVE (SHALL) comentar a diferença de custo; sem ela, pular sem erro.

#### Scenario: Sem chave do Infracost
- **WHEN** o segredo não existe
- **THEN** o job registra no resumo que a estimativa foi pulada e termina com sucesso

