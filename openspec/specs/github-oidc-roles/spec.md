# github-oidc-roles Specification

## Purpose
Roles IAM federadas pelo OIDC do GitHub (plan somente leitura, deploy restrito) e o permissions boundary das roles criadas pelos ambientes.
## Requirements
### Requirement: Federação OIDC sem chaves longas
O acesso do GitHub Actions à AWS DEVE (SHALL) usar o provedor OIDC `token.actions.githubusercontent.com` com audiência `sts.amazonaws.com`. Nenhuma chave de acesso IAM de longa duração é criada.

#### Scenario: Token de outro repositório
- **WHEN** um workflow de outro repositório tenta assumir a role com seu token OIDC
- **THEN** a trust policy nega, porque o `sub` não casa com `repo:<dono>/<repo>:...`

### Requirement: Role de plan somente leitura
A role de plan DEVE (SHALL) ser assumível apenas por pull requests deste repositório, ter só permissões de leitura e escrita restrita ao arquivo de lock do state, e negar explicitamente leitura de valores de segredos.

#### Scenario: Plan tenta ler o token
- **WHEN** a role de plan chama `secretsmanager:GetSecretValue`
- **THEN** a chamada é negada por um Deny explícito

#### Scenario: Push na main tenta usar a role de plan
- **WHEN** um workflow disparado por push na `main` tenta assumir a role de plan
- **THEN** a trust policy nega, porque o `sub` esperado é `repo:<dono>/<repo>:pull_request`

### Requirement: Role de deploy restrita
A role de deploy DEVE (SHALL) ser assumível apenas pela branch `main` ou pelo environment `production` deste repositório, e suas permissões de escrita DEVEM ser limitadas a recursos com o prefixo de nome do projeto ou com a tag `project` do projeto. Curingas só onde a API da AWS não suporta permissão por recurso, com comentário.

#### Scenario: Pull request tenta usar a role de deploy
- **WHEN** um workflow de pull request tenta assumir a role de deploy
- **THEN** a trust policy nega

#### Scenario: Deploy tenta alterar recurso de outro projeto
- **WHEN** a role de deploy tenta apagar uma VPC sem a tag `project` do projeto
- **THEN** a chamada é negada por falta de permissão

### Requirement: Permissions boundary nas roles dos ambientes
Toda role IAM criada pela role de deploy DEVE (SHALL) carregar o permissions boundary `<project>-workload-boundary`, que limita as permissões efetivas a logs, pull do ECR, leitura dos segredos do projeto, `kms:Decrypt` via Secrets Manager e X-Ray.

#### Scenario: Criação de role sem boundary
- **WHEN** a role de deploy chama `iam:CreateRole` sem o permissions boundary do projeto
- **THEN** a chamada é negada pela condição `iam:PermissionsBoundary`

#### Scenario: Política inline ampla em role de ambiente
- **WHEN** alguém anexa uma política inline com `Action: "*"` a uma role de ambiente
- **THEN** as permissões efetivas continuam limitadas ao boundary

