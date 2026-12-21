# repo-tooling Specification

## Purpose
Estrutura do repositório, Makefile, arquivos ignorados e hooks de pre-commit que mantêm a qualidade local igual à do CI.
## Requirements
### Requirement: Estrutura e ferramentas do repositório
O repositório DEVE (SHALL) ter a estrutura alvo (`service/`, `infra/{bootstrap,modules,envs}`, `.github/workflows`, `docs/`, `mock/wiremock/`), um `Makefile` com os alvos `fmt`, `validate`, `lint`, `test`, `scan`, `docs-pdf` e `local-up`, e um `.editorconfig`.

#### Scenario: Alvos do Makefile
- **WHEN** alguém roda `make help`
- **THEN** os alvos `fmt`, `validate`, `lint`, `test`, `scan`, `docs-pdf` e `local-up` aparecem listados

### Requirement: Arquivos sensíveis ignorados
O `.gitignore` DEVE (SHALL) ignorar `*.tfstate*`, `.terraform/`, `.env`, `*.auto.tfvars` e `secrets.tfvars`, e NÃO DEVE ignorar os `terraform.tfvars` de ambiente, que só têm dimensionamento.

#### Scenario: State local não é versionado
- **WHEN** existe `infra/bootstrap/terraform.tfstate`
- **THEN** `git check-ignore infra/bootstrap/terraform.tfstate` confirma que o arquivo é ignorado

#### Scenario: Segredo em arquivo de variáveis não é versionado
- **WHEN** alguém cria `infra/workload/environments/dev/secrets.tfvars` ou um `.env`
- **THEN** o git ignora o arquivo e ele não entra em commit

### Requirement: Hooks de pre-commit
O repositório DEVE (SHALL) ter `.pre-commit-config.yaml` com `terraform fmt`, `gitleaks` e `trivy config`, com versões fixadas.

#### Scenario: Vazamento de segredo bloqueado
- **WHEN** um commit contém algo com formato de token
- **THEN** o hook do gitleaks falha e o commit é recusado

