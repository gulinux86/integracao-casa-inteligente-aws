## MODIFIED Requirements

### Requirement: Entrega com aprovação
O `terraform-deploy.yml` DEVE (SHALL) rodar só por `workflow_dispatch`, com escolha do ambiente (`dev` ou `prod`). Antes de qualquer credencial, DEVE passar pelos gates `test` (`ci.yml`), `validate` (`_terraform-validate.yml`) e `security` (`_security-scan.yml`). O único job com credencial DEVE declarar `environment: <ambiente>`, assumir a role de deploy pela action `ci-templates/aws-terraform-setup`, publicar a imagem com tag igual ao SHA quando ela ainda não existe, rodar `terraform plan -out` e aplicar exatamente esse plan.

#### Scenario: Merge na main
- **WHEN** um pull request é mesclado na `main`
- **THEN** nenhum apply roda até alguém disparar o `terraform-deploy`

#### Scenario: Deploy do prod
- **WHEN** alguém dispara o `terraform-deploy` com `environment: prod`
- **THEN** o job de deploy espera a aprovação do revisor do environment `prod` antes de assumir a role

#### Scenario: Promover a imagem do dev
- **WHEN** o deploy do `prod` recebe `image_tag` com um SHA já publicado
- **THEN** a imagem existente é usada sem novo build

#### Scenario: Primeiro deploy de um ambiente
- **WHEN** o repositório ECR do ambiente não existe
- **THEN** o job aplica um plan salvo restrito a `module.ecr` antes do push

#### Scenario: Deploys concorrentes
- **WHEN** dois deploys do mesmo ambiente são disparados em sequência
- **THEN** o segundo espera o primeiro terminar (`cancel-in-progress: false`)
