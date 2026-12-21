## ADDED Requirements

### Requirement: State por camada
Cada ambiente DEVE (SHALL) ter duas raízes Terraform com state próprio no bucket do bootstrap: `infra/foundation` (rede e cluster ECS), na chave `foundation/<env>/terraform.tfstate`, e `infra/workload` (aplicação), na chave `workload/<env>/terraform.tfstate`.

#### Scenario: Deploy só da aplicação
- **WHEN** o `terraform-deploy` roda com `layer: workload`
- **THEN** só o state `workload/<env>/terraform.tfstate` é planejado e alterado, e a rede e o cluster não aparecem no plan

#### Scenario: Destroy fora de ordem
- **WHEN** o `terraform-destroy` roda com `layer: foundation` e o state do workload do mesmo ambiente ainda tem recursos
- **THEN** o workflow falha antes de qualquer `plan -destroy` do foundation

### Requirement: Contrato entre as camadas
O workload DEVE (SHALL) ler a rede e o cluster só pelas saídas declaradas em `infra/foundation/outputs.tf`, por `terraform_remote_state`, e o CI DEVE conferir sem credencial que toda saída usada pelo workload está declarada.

#### Scenario: Saída removida do foundation
- **WHEN** um PR remove ou renomeia uma saída do foundation que o workload usa
- **THEN** `scripts/check-layer-contract.sh` falha no job de validação, antes de qualquer plan

#### Scenario: State de outro ambiente
- **WHEN** o workload de um ambiente lê um state do foundation cujo `environment` é outro
- **THEN** o `postcondition` do `terraform_remote_state` reprova o plan
