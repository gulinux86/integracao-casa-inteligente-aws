# aws-iam-least-privilege Specification

## Purpose
Roles da task (execução e aplicação) com menor privilégio e tags obrigatórias em todos os recursos.
## Requirements
### Requirement: Execution role mínima
A execution role DEVE (SHALL) permitir só o pull do repositório ECR do ambiente e a escrita no próprio log group.

#### Scenario: Pull de outro repositório
- **WHEN** a execution role tenta puxar imagem de outro repositório
- **THEN** a chamada é negada

### Requirement: Task role mínima
A task role DEVE (SHALL) permitir só `secretsmanager:GetSecretValue` no ARN do segredo do token e, com CMK, `kms:Decrypt` com condição `kms:ViaService`. Curingas só onde a AWS exige, com comentário.

#### Scenario: Leitura de outro segredo
- **WHEN** a aplicação tenta ler outro segredo da conta
- **THEN** a chamada é negada

#### Scenario: Uso direto da CMK
- **WHEN** a task role chama `kms:Decrypt` fora do Secrets Manager
- **THEN** a condição `kms:ViaService` nega

### Requirement: Tags obrigatórias
Todo recurso DEVE (SHALL) ter as tags `project`, `environment`, `managed-by=terraform` e `owner`, aplicadas por `default_tags` do provider.

#### Scenario: Recurso novo
- **WHEN** um recurso é criado pelo ambiente
- **THEN** ele recebe as quatro tags, o que também satisfaz as condições `aws:RequestTag/project` da role de deploy

