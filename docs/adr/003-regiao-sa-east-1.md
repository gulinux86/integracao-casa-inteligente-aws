# ADR 003: Região padrão `sa-east-1`

- Status: substituído pelo [ADR 022](022-regiao-us-east-1.md)
- Data: 2026-12-17

## Contexto

O parceiro é uma API brasileira e os usuários do serviço também. A região precisa oferecer todos os serviços usados.

## Decisão

`sa-east-1` (São Paulo) como valor padrão da variável `region`. Nenhum módulo tem região fixa no código.

Verificação de disponibilidade em `sa-east-1` (tabela pública de serviços regionais da AWS, `https://api.regional-table.region-services.aws.a2z.com/index.json`, consultada em 2026-12-17): ECS, ECR, Elastic Load Balancing, CloudWatch, CloudWatch Logs, KMS, Secrets Manager, WAF, X-Ray e CodeDeploy estão disponíveis. A lista de preços do ECS para `sa-east-1` tem os usos `SAE1-Fargate-ARM-vCPU-Hours` e `SAE1-Fargate-ARM-GB-Hours`, confirmando Fargate em ARM64 (Graviton) na região.

## Alternativas consideradas

- **`us-east-1`**: preços menores e todos os serviços, mas latência maior até a API do parceiro e dados fora do Brasil. Rejeitada como padrão; a diferença de custo está em `docs/custo-finops.md`.

## Consequências

- Preços de `sa-east-1` são mais altos que os de `us-east-1` (ver `docs/custo-finops.md`).
- Trocar de região é mudar uma variável e o bucket de state.
