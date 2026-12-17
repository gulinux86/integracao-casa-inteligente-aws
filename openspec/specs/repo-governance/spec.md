# repo-governance Specification

## Purpose
Governança do repositório: actions fixadas por SHA, permissões mínimas, CODEOWNERS, template de PR e Dependabot.
## Requirements
### Requirement: Actions fixadas e permissões mínimas
Toda action de terceiro DEVE (SHALL) ser referenciada por SHA de commit, e cada workflow e job DEVE declarar `permissions:` mínimas.

#### Scenario: Tag reescrita
- **WHEN** o dono de uma action move uma tag para outro commit
- **THEN** o workflow continua executando o commit fixado

### Requirement: Revisão e atualização de dependências
O repositório DEVE (SHALL) ter `CODEOWNERS`, template de PR com checklist de segurança e custo e Dependabot para GitHub Actions, Maven, Docker e Terraform.

#### Scenario: Nova versão de action
- **WHEN** sai uma versão nova de uma action usada
- **THEN** o Dependabot abre um PR atualizando o SHA

