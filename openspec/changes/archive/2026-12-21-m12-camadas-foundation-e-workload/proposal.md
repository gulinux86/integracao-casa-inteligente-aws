## Why

Cada ambiente era uma raiz Terraform só (`infra/envs/<env>`) com um state só: a rede (VPC, sub-redes, NAT) e a aplicação (ECR, segredos, WAF, ALB, cluster e service ECS, observabilidade) subiam no mesmo `apply`. O dono do projeto discordou desse desenho e pediu a mesma separação do projeto pessoal `eks-terraform`: uma camada `foundation` (base, muda pouco) e uma `workload` (aplicação, muda a cada deploy), cada uma com o próprio state.

## What Changes

- Novas raízes `infra/foundation` (módulos `network` e `ecs-cluster`) e `infra/workload` (módulos `ecr`, `secrets`, `waf`, `alb`, `ecs-service`, `observability`), cada uma com `environments/{dev,prod}/backend.hcl` e `terraform.tfvars`. `infra/envs/` e `infra/modules/` deixam de existir.
- States separados: `foundation/<env>/terraform.tfstate` e `workload/<env>/terraform.tfstate`, no mesmo bucket do bootstrap.
- Cluster ECS sai do módulo `ecs-service` para o novo módulo `ecs-cluster`; o service recebe `cluster_arn` e `cluster_name`.
- O workload lê as saídas do foundation por `terraform_remote_state` (variável `state_bucket`); `infra/foundation/outputs.tf` é o contrato, conferido por `scripts/check-layer-contract.sh` (Makefile `contract` e job no `_terraform-validate.yml`).
- Workflows: entrada `layer` (`foundation`, `workload`, `both`) no `terraform-deploy` e no `terraform-destroy`; deploy aplica foundation e depois workload; destroy faz o inverso e recusa o foundation com workload de pé; `terraform-plan` com um plan e um comentário por camada.
- ADR 023; ADRs 004 e 019 marcados como atualizados; arquitetura (seção de camadas, com antes e depois), runbook, troca do token, README e registro de uso de IA atualizados.

## Capabilities

### New Capabilities

Nenhuma.

### Modified Capabilities

- `terraform-state`: state por camada e por ambiente, e contrato entre as camadas.

## Impact

- Terraform: mesmos recursos e mesmos nomes; muda só a raiz e o state em que cada um vive. Custo inalterado.
- Migração: nenhuma; o dev foi destruído antes e as duas camadas nascem vazias.
- Bootstrap: sem mudança (as roles já acessam qualquer chave do bucket de state).
- Rollback: reverter o PR, com os ambientes destruídos antes.
