## 1. Terraform

- [x] 1.1 `infra/foundation` com `network`, `ecs-cluster`, outputs do contrato e `environments/{dev,prod}`
- [x] 1.2 `infra/workload` com os módulos da aplicação, `terraform_remote_state` do foundation com `postcondition` e `environments/{dev,prod}`
- [x] 1.3 Cluster ECS fora do `ecs-service` (`cluster_arn`, `cluster_name`)
- [x] 1.4 `fmt`, `validate` e `tflint` nas duas raízes; `trivy config` sem achados novos

## 2. Pipeline e ferramentas

- [x] 2.1 `scripts/check-layer-contract.sh`, alvo `make contract` e job no `_terraform-validate.yml`
- [x] 2.2 `terraform-plan`: um plan e um comentário por camada; workload pulado sem foundation; Infracost das duas camadas
- [x] 2.3 `terraform-deploy` e `terraform-destroy` com a entrada `layer` e a ordem entre as camadas
- [x] 2.4 Makefile, Dependabot, `.trivyignore.yaml`, `.gitignore` e `check_metric_filters.py` com os caminhos novos
- [x] 2.5 `actionlint` e `shellcheck` sem achados

## 3. Documentação

- [x] 3.1 ADR 023; ADRs 004 e 019 marcados como atualizados
- [x] 3.2 `docs/ARCHITECTURE.md`: seção de camadas com antes e depois, CI/CD, como subir, como destruir
- [x] 3.3 Runbook, troca do token, SLO, README, notas de entrevista e registro de uso de IA
- [x] 3.4 `make docs-check`
