# Arquitetura e operação

## CI/CD

Três workflows em `.github/workflows/`, todos com actions de terceiros fixadas por SHA de commit, `permissions:` mínimas por job e acesso à AWS só por OIDC (nenhuma chave AWS em lugar nenhum).

| Workflow | Gatilho | O que faz |
|---|---|---|
| `ci.yml` | pull request, `workflow_dispatch`, chamado pelo `deploy.yml` | `mvn verify` com cache e resumo do JaCoCo; hadolint; gitleaks no diff do PR; `trivy fs` das dependências (SARIF); build da imagem e `trivy image` (SARIF com HIGH e CRITICAL; **falha em CRITICAL**) |
| `infra-plan.yml` | pull request que altera `infra/**` | `fmt -check`, `validate` (3 raízes), `tflint`, `checkov`, `trivy config`; assume a role **plan** (somente leitura); `terraform plan -out` do dev; comentário no PR atualizado a cada push; plan como artefato; diferença de custo do Infracost se `INFRACOST_API_KEY` existir (senão pula sem erro) |
| `deploy.yml` | push na `main`, `workflow_dispatch` | Roda o `ci.yml` inteiro; build e push da imagem (tag = SHA, digest registrado no resumo); `terraform plan` de novo com a role **deploy**; **para aqui se `APPLY_ENABLED` não for `true`**; senão espera a aprovação do environment `production`, aplica o plan salvo, faz smoke test e, se algo falhar, volta o service para a task definition anterior e falha explicitamente |

Segurança do deploy (ADR 012): deploy rolling do ECS com circuit breaker e rollback automático (`deployment_circuit_breaker { enable = true, rollback = true }`), `wait_for_steady_state` no Terraform, smoke test pós-deploy (`/health` = 200 e a revisão primária em execução é a do plan, com `rolloutState = COMPLETED`) e rollback explícito pelo workflow. Grupo de concorrência `deploy-dev` sem cancelamento: dois applies nunca rodam juntos.

### Variáveis e segredos do GitHub

Nenhum valor abaixo é segredo, exceto o do Infracost. Configure em **Settings → Secrets and variables → Actions**.

| Nome | Tipo | Valor | Usado por |
|---|---|---|---|
| `AWS_REGION` | variável | `sa-east-1` | todos |
| `AWS_PLAN_ROLE_ARN` | variável | saída `plan_role_arn` do bootstrap | `infra-plan.yml` |
| `AWS_DEPLOY_ROLE_ARN` | variável | saída `deploy_role_arn` do bootstrap | `deploy.yml` |
| `TF_STATE_BUCKET` | variável | saída `state_bucket_name` do bootstrap | `infra-plan.yml`, `deploy.yml` |
| `APPLY_ENABLED` | variável | `false` até querer criar recursos; `true` para aplicar | `deploy.yml` |
| `INFRACOST_API_KEY` | segredo (opcional) | chave gratuita do Infracost | `infra-plan.yml` |

O token do parceiro **não** é variável nem segredo do GitHub: o pipeline nunca o vê.

### Checklist de configuração do GitHub (manual, uma vez)

- [ ] **Branch protection / ruleset na `main`**: exigir pull request; exigir 1 aprovação; exigir revisão dos CODEOWNERS; descartar aprovações em novos commits; bloquear force push e exclusão.
- [ ] **Checks obrigatórios** na `main`: `Build e testes (Maven)`, `Lint do Dockerfile (hadolint)`, `Segredos no diff (gitleaks)`, `Dependências (trivy fs)`, `Imagem e scan (trivy image)` e, quando o PR mexer em infra, `fmt, validate, tflint, checkov, trivy config` e `terraform plan (dev)`.
- [ ] **Environment `production`**: revisores obrigatórios (você mesmo, em conta pessoal); "Prevent self-review" se houver outro revisor; restringir a branches `main` ("Selected branches").
- [ ] **Actions → General**: "Workflow permissions" = Read repository contents; desmarcar "Allow GitHub Actions to create and approve pull requests"; exigir aprovação para workflows de colaboradores externos.
- [ ] **Code security**: habilitar Dependabot alerts e security updates, secret scanning e push protection; code scanning recebe os SARIF do Trivy.
- [ ] Variáveis da tabela acima.

### O que só uma execução real prova (evidências para `docs/evidence/`)

`actionlint` e a revisão estática provam sintaxe, pinagem e permissões. Os comportamentos abaixo só aparecem rodando no GitHub com a conta AWS:

| Evidência | Como capturar |
|---|---|
| Execução verde do `ci.yml` em um PR | Print da aba Checks do PR |
| Comentário do `terraform plan` no PR (e atualização após novo push) | Print do comentário |
| Role de plan recusada fora de PR | Log de um `workflow_dispatch` do `infra-plan` mostrando o job de plan pulado |
| `deploy.yml` parando depois do plan com `APPLY_ENABLED=false` | Print do resumo da execução |
| Aprovação do environment `production` | Print da tela "Review deployments" |
| Smoke test verde e digest da imagem | Resumo da execução do `deploy.yml` |
| Rollback | Fazer um deploy com `/health` quebrado de propósito em um branch de teste e mostrar o resumo "Rollback executado" |
| Achados no Security → Code scanning | Print da lista de alertas do Trivy |
