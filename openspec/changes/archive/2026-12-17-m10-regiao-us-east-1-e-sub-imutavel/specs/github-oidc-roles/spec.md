## MODIFIED Requirements

### Requirement: Federação OIDC sem chaves longas
O acesso do GitHub Actions à AWS DEVE (SHALL) usar o provedor OIDC `token.actions.githubusercontent.com` com audiência `sts.amazonaws.com`, e as trust policies DEVEM aceitar o `sub` deste repositório nos dois formatos do GitHub: `repo:<dono>/<repo>:...` e o imutável `repo:<dono>@<id do dono>/<repo>@<id do repo>:...`. Nenhuma chave de acesso IAM de longa duração é criada.

#### Scenario: Token de outro repositório
- **WHEN** um workflow de outro repositório tenta assumir a role com seu token OIDC
- **THEN** a trust policy nega, porque o `sub` não casa com nenhum dos dois formatos deste repositório

#### Scenario: Repositório com sub imutável
- **WHEN** o job de deploy do environment `dev` envia `repo:<dono>@<id>/<repo>@<id>:environment:dev`
- **THEN** a role de deploy é assumida
