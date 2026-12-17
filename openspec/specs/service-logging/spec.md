# service-logging Specification

## Purpose
Logs JSON estruturados do serviço, com campos usados pelas métricas e mascaramento de credenciais.
## Requirements
### Requirement: Logs JSON estruturados
O serviço DEVE (SHALL) escrever uma linha JSON por evento no stdout com `timestamp`, `level`, `message`, `requestId`, `traceId` quando existir, e os campos do evento (`event`, `upstreamStatus`, `upstreamLatencyMs`). Os eventos `upstream_failure`, `upstream_unauthorized` e `circuit_open` são usados pelos metric filters.

#### Scenario: Falha do parceiro
- **WHEN** as tentativas ao parceiro se esgotam com 5xx
- **THEN** uma linha com `"event":"upstream_failure"` e `upstreamStatus` é emitida

### Requirement: Credenciais nunca aparecem nos logs
O formatter DEVE (SHALL) mascarar cabeçalhos `Authorization`, valores `Bearer`/`Basic`, JWTs e strings opacas longas em mensagem, MDC, pares chave/valor e stack traces. Os ids de correlação (`requestId`, `traceId`) não são mascarados.

#### Scenario: Token em mensagem e exceção
- **WHEN** um evento contém o token na mensagem, no MDC, num par chave/valor e na exceção
- **THEN** a linha JSON não contém o token

