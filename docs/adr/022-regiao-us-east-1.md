# ADR 022: Região padrão `us-east-1`

- Status: aceito
- Data: 2026-12-17
- Substitui o [ADR 003](003-regiao-sa-east-1.md)

## Contexto

O ADR 003 escolheu `sa-east-1` por latência até a API brasileira do parceiro e por residência de dados. Antes do primeiro deploy, o dono do projeto pediu a região padrão da conta, `us-east-1`, a mesma dos outros projetos dela (como o `eks-terraform`).

## Decisão

`us-east-1` como padrão da variável `region` no bootstrap e nos ambientes, em `infra/envs/<env>/backend.hcl` e nos workflows. O bucket de state foi recriado em `us-east-1` (o nome inclui a região); o de `sa-east-1` estava vazio e foi apagado. Nenhum ambiente tinha sido aplicado.

## Consequências

- Custo estimado ~39% (dev) e ~41% (prod) menor (`docs/custo-finops.md`).
- Latência maior até a API do parceiro, que é brasileira. Os timeouts do cliente (`docs/ARCHITECTURE.md`, resiliência) continuam valendo; a latência real aparece na métrica `UpstreamLatency` depois do deploy.
- Dados de resposta do parceiro transitam e ficam em logs fora do Brasil. A aplicação não grava o corpo das respostas nos logs.
- Voltar para `sa-east-1` é o mesmo procedimento ao contrário: trocar a região nesses arquivos e recriar o bucket de state, com os ambientes destruídos antes.
