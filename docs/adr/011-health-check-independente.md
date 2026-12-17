# ADR 011: `/health` não depende do parceiro

- Status: aceito
- Data: 2026-12-17

## Contexto

O ALB usa o health check para decidir quais tasks recebem tráfego, e o ECS substitui tasks que falham nele.

## Decisão

`/health` responde `{"status":"UP"}` a partir do estado do próprio processo (Actuator só com o indicador `ping`), sem chamar o parceiro nem ler o segredo.

## Alternativas consideradas

- **Health check que chama o parceiro**: uma queda do parceiro marcaria todas as tasks como não saudáveis, o ECS as reciclaria em loop e o serviço responderia 502/503 do ALB em vez de um 503 controlado com `Retry-After`. Rejeitada.
- **Readiness com o estado do circuit breaker**: mesmo problema, em menor escala. Rejeitada.

## Consequências

- A saúde do parceiro é observada por métricas e alarmes (`upstream_failure`, `circuit_open`), não pelo health check.
