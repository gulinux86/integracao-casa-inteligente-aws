# log-metrics Specification

## Purpose
Métricas do CloudWatch derivadas dos logs JSON, com os padrões testados contra logs reais no CI.
## Requirements
### Requirement: Métricas a partir dos logs
O módulo DEVE (SHALL) criar metric filters JSON no log group da aplicação para `upstream_failure`, `upstream_unauthorized`, `circuit_open`, `secret_access_failure`, requisições e erros 5xx de `/dispositivos` e latências, no namespace `CasaInteligente/<env>`, a partir de `metric-filters.json`.

#### Scenario: Falha do parceiro
- **WHEN** a aplicação registra `{"event":"upstream_failure",...}`
- **THEN** a métrica `UpstreamFailures` recebe 1

### Requirement: Padrões testados contra logs reais
O CI DEVE (SHALL) rodar `scripts/check_metric_filters.py` sobre os logs gerados pelos testes de integração com WireMock e falhar se algum padrão não casar com nenhuma linha ou casar com eventos que não deveria.

#### Scenario: Campo renomeado no código
- **WHEN** alguém renomeia o campo `event` no formatter de log
- **THEN** o script reprova e o PR fica bloqueado

