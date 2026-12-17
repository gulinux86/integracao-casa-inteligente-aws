# github-oidc-roles Specification

## Purpose
Roles IAM federadas pelo OIDC do GitHub (plan somente leitura, deploy restrito) e o permissions boundary das roles criadas pelos ambientes.
## Requirements
### Requirement: Federação OIDC sem chaves longas
O acesso do GitHub Actions à AWS DEVE (SHALL) usar o provedor OIDC `token.actions.githubusercontent.com` com audiência `sts.amazonaws.com`, e as trust policies DEVEM aceitar o `sub` deste repositório nos dois formatos do GitHub: `repo:<dono>/<repo>:...` e o imutável `repo:<dono>@<id do dono>/<repo>@<id do repo>:...`. Nenhuma chave de acesso IAM de longa duração é criada.

#### Scenario: Token de outro repositório
- **WHEN** um workflow de outro repositório tenta assumir a role com seu token OIDC
- **THEN** a trust policy nega, porque o `sub` não casa com nenhum dos dois formatos deste repositório

#### Scenario: Repositório com sub imutável
- **WHEN** o job de deploy do environment `dev` envia `repo:<dono>@<id>/<repo>@<id>:environment:dev`
- **THEN** a role de deploy é assumida

### Requirement: Role de plan somente leitura
A role de plan DEVE (SHALL) ser assumível apenas por pull requests deste repositório e por jobs da `main` sem environment (plan sob demanda), ter só permissões de leitura e escrita restrita ao arquivo de lock do state, e negar explicitamente leitura de valores de segredos.

#### Scenario: Plan tenta ler o token
- **WHEN** a role de plan chama `secretsmanager:GetSecretValue`
- **THEN** a chamada é negada por um Deny explícito

#### Scenario: Outra branch tenta usar a role de plan
- **WHEN** um workflow disparado em uma branch diferente da `main`, fora de pull request, tenta assumir a role de plan
- **THEN** a trust policy nega

### Requirement: Role de deploy restrita
A role de deploy DEVE (SHALL) ser assumível apenas por jobs que declaram o environment `dev` ou `prod` deste repositório, e suas permissões de escrita DEVEM ser limitadas a recursos com o prefixo de nome do projeto ou com a tag `project` do projeto, distribuídas em duas managed policies (`compute` e `support`) para caber no limite de tamanho da AWS. Curingas só onde a API da AWS não suporta permissão por recurso, com comentário.

#### Scenario: Pull request tenta usar a role de deploy
- **WHEN** um workflow de pull request tenta assumir a role de deploy
- **THEN** a trust policy nega, porque o `sub` não é `environment:dev` nem `environment:prod`

#### Scenario: Push na main sem environment
- **WHEN** um job da `main` que não declara environment tenta assumir a role de deploy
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

