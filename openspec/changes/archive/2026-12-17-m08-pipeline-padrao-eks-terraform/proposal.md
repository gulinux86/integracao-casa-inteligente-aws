## Why

O pipeline de deploy deve seguir o mesmo modelo do projeto `eks-terraform` do autor, para que os repositórios de plataforma tenham um fluxo único: deploy manual por ambiente, gates sem credencial reaproveitados entre PR e deploy, um único job preso ao GitHub Environment e autenticação pela action compartilhada `ci-templates/aws-terraform-setup`.

O primeiro apply real do bootstrap também mostrou que a política de deploy passava do limite de 6.144 caracteres de uma managed policy da AWS.

## What Changes

- **BREAKING** `deploy.yml` e `infra-plan.yml` saem. Entram:
  - `terraform-deploy.yml`: só `workflow_dispatch`, com escolha de ambiente (`dev`, `prod`) e `image_tag` opcional; gates `test` (`ci.yml`), `validate` (`_terraform-validate.yml`) e `security` (`_security-scan.yml`); um job `deploy` com `environment: <ambiente>` e concorrência por ambiente, que cria o ECR no primeiro deploy, faz build e push só se a imagem não existe, plan salvo, apply do plan, smoke test e rollback.
  - `terraform-plan.yml`: plan somente leitura em PR (sempre dev) e sob demanda (ambiente escolhido), comentário único no PR, `-lock=false`, Infracost opcional.
  - `_terraform-validate.yml` e `_security-scan.yml` reutilizáveis; `security-scan.yml` e `lint.yml` (actionlint e shellcheck com checksum) em PR.
- **BREAKING** `APPLY_ENABLED` deixa de existir: o disparo manual é a chave. O environment `production` dá lugar a `dev` e `prod`, os dois restritos à `main`, e o `prod` exige aprovação.
- Role ARNs e bucket de state viram secrets (`AWS_PLAN_ROLE_ARN`, `AWS_DEPLOY_ROLE_ARN`, `TF_STATE_BUCKET`); o repositório é público e o nome do bucket inclui o ID da conta. `infra/envs/<env>/backend.hcl` guarda só chave e região.
- `ci.yml` recebe o input `upload-sarif`; em PR o envio segue a variável `CODE_SCANNING_ENABLED`.
- Bootstrap: a role de deploy confia em `environment:dev` e `environment:prod`; a role de plan também em `ref:refs/heads/main` (plan manual); a política de deploy vira duas (`compute` e `support`).

## Capabilities

### New Capabilities
- Nenhuma.

### Modified Capabilities
- `deploy-pipeline`: deploy manual por ambiente com gates reutilizáveis.
- `infra-plan-pipeline`: plan em PR e sob demanda, validação em workflow reutilizável.
- `github-oidc-roles`: trust por environment e política dividida.

## Impact

- **Custo**: nenhum recurso novo além do bootstrap (bucket S3 e IAM, centavos por mês). Os ambientes só são criados quando alguém dispara o `terraform-deploy`.
- **Rollback**: reverter o commit traz os workflows antigos de volta; o bootstrap volta com `deploy_environment_names = ["production"]` e um novo apply.
