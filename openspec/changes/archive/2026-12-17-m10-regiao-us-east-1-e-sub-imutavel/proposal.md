## Why

O primeiro deploy pelo `terraform-deploy` falhou ao assumir a role: este repositório usa o formato imutável do `sub` do OIDC (`repo:<dono>@<id>/<repo>@<id>`), e o trust só aceitava o clássico. Logo depois, o dono do projeto pediu a região padrão da conta, `us-east-1`, antes de qualquer ambiente ser criado.

## What Changes

- Trust das roles de plan e deploy aceita os dois formatos de `sub` (variáveis `github_owner_id` e `github_repo_id` no bootstrap).
- **BREAKING** Região padrão `us-east-1` no bootstrap, nos ambientes, em `backend.hcl` e nos workflows. O bucket de state foi recriado em `us-east-1`; o de `sa-east-1`, vazio, foi apagado.
- ADR 022 substitui o ADR 003; custo, runbook, arquitetura e diagrama atualizados.

## Capabilities

### New Capabilities
- Nenhuma.

### Modified Capabilities
- `github-oidc-roles`: dois formatos de `sub`.
- `cost-finops`: estimativa na região padrão `us-east-1`.

## Impact

- **Custo**: ~39% (dev) e ~41% (prod) menor que em `sa-east-1`.
- **Rollback**: trocar a região de volta e recriar o bucket de state, sem ambientes aplicados.
