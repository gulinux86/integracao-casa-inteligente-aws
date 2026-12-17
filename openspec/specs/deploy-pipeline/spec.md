# deploy-pipeline Specification

## Purpose
TBD - created by archiving change m04-pipelines-ci-cd. Update Purpose after archive.
## Requirements
### Requirement: Entrega com aprovação
O `deploy.yml` DEVE (SHALL), em push na `main`, rodar o CI, publicar a imagem com tag igual ao SHA (registrando o digest), rodar `terraform plan`, esperar a aprovação do environment `production` e aplicar exatamente o plan salvo com a role de deploy.

#### Scenario: Apply desligado
- **WHEN** `APPLY_ENABLED` não é `true`
- **THEN** o workflow termina depois do plan, sem criar recursos

#### Scenario: Deploys concorrentes
- **WHEN** dois pushes chegam na `main` em sequência
- **THEN** o segundo deploy espera o primeiro terminar (`cancel-in-progress: false`)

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

