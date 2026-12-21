## Context

Modelo de referência: o repositório `eks-terraform` do dono do projeto, com `bootstrap/`, `foundation/` e `workload/`, cada camada com `environments/<env>/backend.hcl` e o workload lendo o foundation por `terraform_remote_state`, conferido por `scripts/check-layer-contract.sh`.

## Goals / Non-Goals

**Goals:** state separado por camada; deploy da aplicação sem acesso de escrita à rede; mesmo layout e mesma convenção de workflows do `eks-terraform`.

**Non-Goals:** mudar recursos, nomes ou dimensionamento; mexer no bootstrap; migrar state existente.

## Decisions

- **Foundation = rede + cluster ECS**: como no `eks-terraform`, em que o cluster é base e o ALB (`platform-ingress`) é workload. O cluster ECS não tem custo próprio e muda raramente.
- **ECR no workload**, não no bootstrap: o bootstrap é aplicado à mão e o ECR é por ambiente; o workflow já cria o ECR no primeiro deploy.
- **`terraform_remote_state` com bucket por variável** (`state_bucket`, vindo do secret `TF_STATE_BUCKET`): o nome do bucket contém o ID da conta e não pode ir para o repositório.
- **Guardas**: `postcondition` no `terraform_remote_state` que compara o `environment` do foundation com o do workload (um bloco `check` só geraria aviso); o plan do workload é pulado quando o foundation do ambiente não tem saídas; o destroy do foundation é recusado se o state do workload tiver recursos gerenciados.

## Risks / Trade-offs

- Renomear uma saída do foundation quebra o workload → o script de contrato falha no PR (só nomes, não tipos).
- Ordem obrigatória de apply e destroy → `layer: both` resolve nos dois sentidos.
- O primeiro PR desta mudança compara Infracost contra uma base sem as novas raízes → o passo é opcional e só roda com `INFRACOST_API_KEY`.
