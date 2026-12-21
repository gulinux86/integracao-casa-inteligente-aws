# ADR 015: Métricas da aplicação via metric filters nos logs JSON

- Status: aceito
- Data: 2026-12-17

## Contexto

Os alarmes precisam de métricas da aplicação (falhas do parceiro, 401 do parceiro, circuit breaker, SLI de `/dispositivos`), além das métricas nativas do ALB e do ECS.

## Decisão

Metric filters do CloudWatch Logs sobre os logs JSON (`infra/workload/modules/observability/metric-filters.json`), no namespace `CasaInteligente/<env>`. Os mesmos padrões são testados no CI contra as linhas de log que os testes de integração com WireMock produzem (`scripts/check_metric_filters.py`).

## Alternativas consideradas

- **Micrometer com exportador CloudWatch (`PutMetricData`)**: mais uma dependência, chamadas pagas de API e permissão a mais na task role. Rejeitada.
- **Embedded Metric Format (EMF)**: métricas dentro das linhas de log, sem chamada de API; exige formatar blocos `_aws` no log. Boa evolução se o número de métricas crescer. Adiada.
- **Prometheus + Amazon Managed Prometheus/Grafana**: ecossistema rico, mas custo e peças demais para um serviço. Rejeitada.

## Consequências

- Uma métrica nova é uma linha no JSON e um evento no código, sem deploy de infraestrutura extra.
- O formato do log vira contrato: mudar o nome de um campo quebra a métrica, e o script do CI pega isso.
