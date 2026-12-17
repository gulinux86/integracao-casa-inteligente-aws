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

