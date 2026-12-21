# ADR 023: Camadas `foundation` e `workload`, cada uma com o próprio state

- Status: aceito
- Data: 2026-12-21
- Atualiza os ADRs [004](004-layout-do-state.md) (layout do state) e [019](019-ambientes-dev-e-prod.md) (raízes por ambiente)

## Contexto

Até aqui cada ambiente era uma raiz só (`infra/envs/dev` e `infra/envs/prod`, com arquivos iguais) e um state só (`<env>/terraform.tfstate`). A rede (VPC, sub-redes, NAT, flow logs) e a aplicação (ECR, segredos, WAF, ALB, cluster e service ECS, observabilidade) subiam e caíam no mesmo `terraform apply`.

O dono do projeto discordou desse desenho e pediu a mesma separação do projeto pessoal `eks-terraform`, que divide a base (`foundation`) do que roda sobre ela (`workload`), cada uma com o próprio state. Os motivos do dono do projeto: reduzir o *blast radius* (um erro num deploy da aplicação não atinge a rede nem o cluster), facilitar a manutenção (cada camada muda, é revisada e aplicada separadamente) e as vantagens de um state por camada (plans menores, locks independentes, aplicação destruída e recriada sem tocar a base).

## Decisão

Três camadas, cada uma com state próprio no mesmo bucket do bootstrap:

| Camada | Pasta | Conteúdo | State |
|---|---|---|---|
| bootstrap | `infra/bootstrap` | bucket de state, OIDC, roles de plan e deploy, boundary (sem mudança) | local |
| foundation | `infra/foundation` | módulos `network` e `ecs-cluster` (o cluster saiu do módulo `ecs-service`) | `foundation/<env>/terraform.tfstate` |
| workload | `infra/workload` | módulos `ecr`, `secrets`, `waf`, `alb`, `ecs-service`, `observability` | `workload/<env>/terraform.tfstate` |

- **Uma raiz por camada**, com `environments/<env>/backend.hcl` e `environments/<env>/terraform.tfvars`, como no `eks-terraform`. Os módulos ficam dentro da camada que os usa (`infra/<camada>/modules/`).
- **Contrato entre as camadas**: o workload lê as saídas do foundation por `terraform_remote_state`, só leitura. `infra/foundation/outputs.tf` é o contrato; `scripts/check-layer-contract.sh` confere no CI, sem credencial, que toda saída usada pelo workload existe. Um `postcondition` no `terraform_remote_state` do workload reprova o plan se o state do foundation não existir ou for de outro ambiente.
- **Pipeline**: `terraform-deploy` e `terraform-destroy` ganham a entrada `layer` (`foundation`, `workload` ou `both`). O deploy aplica foundation e depois workload; o destroy faz o inverso e recusa destruir o foundation enquanto o workload do ambiente tiver recursos. O `terraform-plan` roda um plan por camada, com um comentário por camada no PR, e pula o workload se o foundation do ambiente não estiver aplicado.
- **Nomes dos recursos não mudam** (`casa-inteligente-<env>-cluster` etc.), então runbook, alarmes e workflows continuam apontando para os mesmos nomes.
- **Sem migração de state**: o dev foi destruído antes da mudança, e as duas camadas nasceram vazias. Nenhum `terraform state mv` foi necessário.

## Alternativas consideradas

- **Manter uma raiz por ambiente**: mais simples para um único serviço, mas um deploy da aplicação planeja e pode alterar a rede. Rejeitada pelo dono do projeto.
- **Ler a rede por `data` sources com filtro de tag**, em vez de `terraform_remote_state`: sem acesso ao state do foundation, mas o contrato fica implícito (tags) e não há como conferi-lo no CI. Rejeitada; é o mesmo critério do `eks-terraform`.
- **Saídas em SSM Parameter Store**: desacopla as camadas do backend, mas cria recursos a mais e a role de plan nega a leitura de parâmetros do SSM de propósito (`infra/bootstrap/oidc.tf`). Rejeitada.
- **ECR no bootstrap**, como no `eks-terraform`: o repositório sobreviveria aos destroys do ambiente, mas o bootstrap é aplicado à mão e o ECR é por ambiente. Mantido no workload.

## Consequências

- Um deploy só da aplicação (`layer: workload`) não planeja nem altera VPC, NAT ou cluster. O raio de impacto de um erro no workload fica menor.
- O primeiro deploy de um ambiente precisa das duas camadas, nesta ordem (`layer: both` resolve). Destruir é na ordem inversa.
- Renomear uma saída do foundation exige mudar o workload junto; o script de contrato pega a quebra no PR, mas confere só nomes, não tipos.
- Para inspecionar um ambiente localmente, cada camada tem o próprio `init` com `-backend-config=environments/<env>/backend.hcl` (comandos em `docs/ARCHITECTURE.md`).
- As roles do bootstrap já liam e gravavam qualquer chave do bucket de state: o bootstrap não precisou ser reaplicado.
