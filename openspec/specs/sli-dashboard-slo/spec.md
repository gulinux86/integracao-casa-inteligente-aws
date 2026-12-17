# sli-dashboard-slo Specification

## Purpose
Dashboard de SLIs de `/dispositivos`, SLO proposto, política de error budget e alertas de burn rate.
## Requirements
### Requirement: Dashboard de SLIs
O módulo DEVE (SHALL) criar um dashboard com disponibilidade de `/dispositivos` (não-5xx sobre total), latência p50/p95/p99, taxa de falha do parceiro, falhas de autenticação do token, quantidade de tasks, CPU, memória e estado dos alarmes.

#### Scenario: Incidente do parceiro
- **WHEN** o parceiro fica fora do ar
- **THEN** o dashboard mostra a queda de disponibilidade junto com a subida de `UpstreamFailures` e `CircuitOpen`

### Requirement: SLO e burn rate
`docs/slo.md` DEVE (SHALL) propor SLIs e um SLO para `/dispositivos`, explicar SLI, SLO e SLA, mostrar o limite imposto pelo parceiro, definir a política de error budget e os alertas de burn rate em múltiplas janelas, implementados como alarmes compostos.

#### Scenario: Consumo acelerado do budget
- **WHEN** a taxa de erro passa de 7,2% na última hora e nos últimos 5 minutos
- **THEN** o alarme composto `slo-burn-fast` dispara

