# terraform-state Specification

## Purpose
State remoto do Terraform em S3 com lock nativo, criptografia e proteção contra exclusão, criado pela camada bootstrap.
## Requirements
### Requirement: Bucket de state endurecido
A camada `infra/bootstrap` DEVE (SHALL) criar um bucket S3 de state com versionamento, criptografia SSE-KMS, bloqueio total de acesso público, política que nega requisições sem TLS e lifecycle que expira versões não correntes.

#### Scenario: Requisição sem TLS negada
- **WHEN** um cliente acessa o bucket com `aws:SecureTransport = false`
- **THEN** a política do bucket nega a requisição

#### Scenario: Versão antiga expira
- **WHEN** uma versão não corrente do state passa do número de dias de `noncurrent_version_retention_days`
- **THEN** a regra de lifecycle a remove

### Requirement: Lock nativo
Os ambientes DEVEM (SHALL) usar o backend S3 com `use_lockfile = true` (Terraform >= 1.10), sem tabela DynamoDB.

#### Scenario: Dois applies concorrentes
- **WHEN** um segundo `terraform apply` começa enquanto existe `<key>.tflock`
- **THEN** o segundo falha ao adquirir o lock

### Requirement: Bootstrap sem segredos nos outputs
Os outputs do bootstrap DEVEM (SHALL) expor apenas o nome do bucket, a região e os ARNs das roles.

#### Scenario: Leitura dos outputs
- **WHEN** o usuário roda `terraform output` em `infra/bootstrap`
- **THEN** só aparecem `state_bucket_name`, `region`, `plan_role_arn`, `deploy_role_arn`, `oidc_provider_arn` e `workload_permissions_boundary_arn`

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

