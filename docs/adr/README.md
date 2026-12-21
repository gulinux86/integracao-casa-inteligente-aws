# Registros de decisão de arquitetura (ADR)

Formato: contexto, decisão, alternativas consideradas, consequências. Status possíveis: aceito, substituído, rejeitado.

| Nº | Título | Status |
|---|---|---|
| [001](001-stack-java-spring-boot.md) | Stack: Java 21, Spring Boot e Maven | aceito |
| [002](002-ecs-fargate-em-vez-de-eks.md) | Compute: ECS Fargate em vez de EKS | aceito |
| [003](003-regiao-sa-east-1.md) | Região padrão `sa-east-1` | substituído pelo 022 |
| [004](004-layout-do-state.md) | Layout do state: bootstrap local e backend S3 com lock nativo | aceito |
| [005](005-resiliencia-resilience4j.md) | Resiliência com Resilience4j e Spring Boot 4.0 | aceito |
| [006](006-imagem-base-distroless.md) | Imagem base distroless Debian 13 | aceito |
| [007](007-permissions-boundary.md) | Permissions boundary nas roles criadas pelo pipeline | aceito |
| [008](008-rede-e-nat.md) | Rede em duas AZs e NAT por variável | aceito |
| [009](009-https-opcional.md) | HTTPS quando houver certificado | aceito |
| [010](010-segredo-e-kms.md) | Token no Secrets Manager lido em runtime; KMS gerenciada por padrão | aceito |
| [011](011-health-check-independente.md) | `/health` não depende do parceiro | aceito |
| [012](012-deploy-rolling-com-rollback.md) | Deploy rolling com circuit breaker, smoke test e rollback | aceito |
| [013](013-scanners-por-imagem-fixada.md) | Scanners no CI por imagem fixada por digest | aceito |
| [014](014-tracing-nao-implementado.md) | Tracing com OpenTelemetry/X-Ray não implementado agora | aceito |
| [015](015-metricas-por-metric-filters.md) | Métricas da aplicação via metric filters nos logs | aceito |
| [016](016-api-key-na-aplicacao.md) | API key validada na aplicação | aceito |
| [017](017-waf-por-ambiente.md) | AWS WAF por variável (prod sim, dev não) | aceito |
| [018](018-blue-green-nao-implementado.md) | Blue/green não implementado (nativo do ECS ou CodeDeploy) | aceito (revisado em 2026-12-21) |
| [019](019-ambientes-dev-e-prod.md) | Ambientes dev e prod como raízes separadas | aceito |
| [020](020-idioma.md) | Documentação em português, código em inglês | aceito |
| [021](021-pipeline-modelo-eks-terraform.md) | Pipeline no modelo do `eks-terraform`: deploy manual por ambiente | aceito |
| [022](022-regiao-us-east-1.md) | Região padrão `us-east-1` | aceito |
| [023](023-camadas-foundation-e-workload.md) | Camadas `foundation` e `workload`, cada uma com o próprio state | aceito |
