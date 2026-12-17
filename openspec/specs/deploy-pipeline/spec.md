# deploy-pipeline Specification

## Purpose
Deploy manual por ambiente (modelo do `eks-terraform`): gates sem credencial, aprovação no prod, apply do plan salvo, smoke test e rollback.
## Requirements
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

### Requirement: Smoke test e rollback
Depois do apply, o workflow DEVE (SHALL) conferir que o service está estável, que a revisão primária é a do plan com rollout `COMPLETED` e que `/health` responde 200; se o apply ou o smoke test falhar, DEVE voltar o service para a task definition anterior e falhar explicitamente.

#### Scenario: Versão nova quebrada
- **WHEN** `/health` não responde 200 depois do deploy
- **THEN** o service volta para a task definition anterior e a execução termina com erro "Deploy revertido"

### Requirement: Credenciais só por OIDC
Nenhum workflow DEVE (SHALL) usar chave AWS de longa duração; o acesso é por `configure-aws-credentials` com `role-to-assume` e `id-token: write` só nos jobs que precisam.

#### Scenario: Busca por chaves
- **WHEN** alguém procura `aws-access-key-id` ou `AWS_SECRET_ACCESS_KEY` nos workflows
- **THEN** não encontra nenhuma ocorrência

