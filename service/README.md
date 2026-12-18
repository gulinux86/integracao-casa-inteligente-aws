# Serviço de integração

Spring Boot 4.0.11, Java 21, Maven. Endpoints:

| Endpoint | Comportamento |
|---|---|
| `GET /dispositivos` | Chama o parceiro e devolve o JSON sem alteração. Falhas viram `application/problem+json` (503 com `Retry-After` ou 502). |
| `GET /health` | `{"status":"UP"}`. Não chama o parceiro. |

## Configuração (variáveis de ambiente)

| Variável | Padrão | Uso |
|---|---|---|
| `UPSTREAM_URL` | endpoint de listagem do parceiro | URL completa |
| `UPSTREAM_METHOD` | `POST` | Método HTTP, conforme a documentação do parceiro |
| `UPSTREAM_BODY` | `{"tamanhoPagina":20,"pagina":1,"origem":"todos"}` | Corpo JSON enviado sem alteração com `Content-Type: application/json`; vazio não envia corpo |
| `UPSTREAM_RETRYABLE` | `true` | Permite retry; a listagem só consulta dados, então repetir é seguro mesmo em POST. Sem valor, só métodos idempotentes têm retry |
| `UPSTREAM_AUTH_HEADER` | `Authorization` | Nome do cabeçalho de autenticação |
| `UPSTREAM_AUTH_SCHEME` | `Bearer` | Prefixo do valor; vazio envia só o token |
| `UPSTREAM_CONNECT_TIMEOUT` / `UPSTREAM_READ_TIMEOUT` | `2s` / `5s` | Timeouts |
| `UPSTREAM_RETRY_AFTER` | `30s` | Valor do `Retry-After` nas respostas 503 |
| `TOKEN_SOURCE` | `aws` | `aws` (Secrets Manager) ou `env` (só profile `local`) |
| `TOKEN_SECRET_ID` | sem padrão | Nome ou ARN do segredo; obrigatório com `aws` |
| `TOKEN_CACHE_TTL` | `300s` | Cache do token |
| `RETRY_MAX_ATTEMPTS`, `RETRY_WAIT` | `3`, `200ms` | Retry exponencial (x2) com jitter de 50% |
| `CB_WINDOW_SIZE`, `CB_MIN_CALLS`, `CB_FAILURE_RATE`, `CB_OPEN_WAIT` | `20`, `10`, `50`, `30s` | Circuit breaker |

## Rodar e testar

```bash
mvn -B verify                       # testes unitários e de integração (WireMock) + JaCoCo (mínimo 70% de linhas)
docker build -t svc:test .          # imagem
make local-up                       # na raiz: serviço + WireMock (porta 8080; mude com SERVICE_PORT)
curl localhost:8080/health
curl localhost:8080/dispositivos
```

## Imagem

- Build multi-stage: `maven:3.9-eclipse-temurin-21` → `gcr.io/distroless/cc-debian13:nonroot` (ambas por digest), com uma JRE 21 mínima montada por `jlink` num estágio próprio a partir de `eclipse-temurin:21-jdk-noble` (lista de módulos no Dockerfile; ADR 006).
- Usuário `65532:65532`, sem shell, raiz somente leitura (só `/tmp` gravável), `-XX:MaxRAMPercentage=75.0`.
- Tamanho: aparece no log e no resumo do job "Imagem e scan (trivy image)" do CI. A camada da aplicação tem ~100 KB; as dependências ficam em camada própria e são reaproveitadas entre builds.
- `trivy image`: 0 HIGH e 0 CRITICAL (2026-12-17). O gate do CI falha em HIGH ou CRITICAL.
- Label `org.opencontainers.image.revision` com o SHA do git (`--build-arg GIT_SHA=...`).
