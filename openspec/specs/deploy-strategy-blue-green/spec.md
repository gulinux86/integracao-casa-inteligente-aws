# deploy-strategy-blue-green Specification

## Purpose
Registro da decisão sobre blue/green (nativo do ECS ou CodeDeploy) e do caminho de migração.
## Requirements
### Requirement: Decisão registrada sobre blue/green
O projeto DEVE (SHALL) manter um ADR que explica por que o blue/green não foi implementado, compara o blue/green nativo do ECS com o do CodeDeploy, cita as fontes consultadas e descreve o caminho de migração para o nativo a partir do deploy rolling com circuit breaker.

#### Scenario: Pergunta na entrevista
- **WHEN** alguém pergunta por que não há blue/green
- **THEN** o ADR 018 mostra o motivo, o custo de complexidade e os passos de migração

