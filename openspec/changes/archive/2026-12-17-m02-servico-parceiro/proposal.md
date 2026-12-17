## Why

O case pede um serviço que exponha `GET /dispositivos` (proxy autenticado para a API do parceiro) e `GET /health`, rodando em contêiner enxuto, sem root, lendo o token do parceiro em tempo de execução e resistente a falhas do parceiro.

Requisitos do case cobertos: **RT01** (contêiner), **RT04** (leitura do segredo em runtime), **RT05** (logs estruturados), **RT10** (timeouts, retry com backoff, circuit breaker).

## What Changes

- Serviço Spring Boot 4.0 (Java 21, Maven) em `service/`.
- `GET /dispositivos` devolve o JSON do parceiro sem alterar; método, cabeçalho e esquema de autenticação são configuração.
- Erros do parceiro viram problem details (RFC 9457, sucessor da RFC 7807): 503 com `Retry-After` para timeout, 5xx e circuito aberto; 502 para 401/403 e outros 4xx.
- Token lido do Secrets Manager com cache curto e releitura única após 401. `TOKEN_SOURCE=env` só no profile `local`.
- Resilience4j: timeouts, retry exponencial com jitter só para métodos idempotentes, circuit breaker.
- Logs JSON com mascaramento de credenciais.
- Dockerfile multi-stage com base distroless, `docker-compose.yml` com WireMock e stubs em `mock/wiremock/`.
- ADR 005 (biblioteca de resiliência e versão do Spring Boot) e ADR 006 (imagem base).

## Capabilities

### New Capabilities
- `partner-devices-api`: endpoints `/dispositivos` e `/health`, mapeamento de erros e resiliência.
- `partner-token`: leitura do token em runtime, cache e renovação após 401.
- `service-logging`: logs JSON com campos fixos e mascaramento de segredos.
- `service-container`: imagem multi-stage, não-root, raiz somente leitura e ambiente local com WireMock.

### Modified Capabilities
- Nenhuma.

## Impact

- Novos: `service/`, `mock/wiremock/`, `docker-compose.yml`.
- **Custo**: nenhum recurso AWS novo nesta mudança. Em runtime, cada leitura do segredo é uma chamada paga ao Secrets Manager (US$ 0,05 por 10 mil chamadas, estimativa); o cache de 300 s limita a ~288 chamadas/dia por task.
- **Rollback**: o serviço ainda não está publicado; reverter é `git revert` do commit. Depois do deploy (Mudança 04), o rollback é voltar o ECS para a task definition anterior.
