## MODIFIED Requirements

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

### Requirement: Role de plan somente leitura
A role de plan DEVE (SHALL) ser assumível apenas por pull requests deste repositório e por jobs da `main` sem environment (plan sob demanda), ter só permissões de leitura e escrita restrita ao arquivo de lock do state, e negar explicitamente leitura de valores de segredos.

#### Scenario: Plan tenta ler o token
- **WHEN** a role de plan chama `secretsmanager:GetSecretValue`
- **THEN** a chamada é negada por um Deny explícito

#### Scenario: Outra branch tenta usar a role de plan
- **WHEN** um workflow disparado em uma branch diferente da `main`, fora de pull request, tenta assumir a role de plan
- **THEN** a trust policy nega
