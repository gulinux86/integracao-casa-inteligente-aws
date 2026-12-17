## Context

Serviço único, sem estado, que encaminha uma chamada autenticada ao parceiro. O contrato do parceiro (cabeçalho, método, formato) não está confirmado, então nada disso é modelado em código.

## Goals / Non-Goals

**Goals:** proxy fiel ao parceiro; falhas do parceiro isoladas e previsíveis; token trocável sem deploy; logs que alimentam métricas.

**Non-Goals:** cache da resposta do parceiro; modelagem dos campos de dispositivo; autenticação de clientes (Mudança 06).

## Decisions

1. **Spring Boot 4.0.11 + `resilience4j-spring-boot4` 2.4.0** (ADR 005). O starter do Resilience4j 2.4.0 é compilado contra `spring-boot-autoconfigure` 4.0.0, então a linha 4.0 é a mais recente com compatibilidade declarada. *Alternativas*: Spring Boot 4.2 (mais nova, sem compatibilidade declarada pelo Resilience4j); Spring Retry + Spring Cloud Circuit Breaker (duas bibliotecas e uma camada de abstração a mais); Failsafe (sem integração de configuração com o Spring). Rejeitadas.
2. **Decorators programáticos em vez de anotações** (`Retry.decorateSupplier(CircuitBreaker.decorateSupplier(...))`): ordem explícita (retry por fora do circuit breaker, igual ao padrão das anotações), sem AOP e fácil de testar. Configuração continua toda no `application.yml`.
3. **Renovação do token fora do retry**: 401/403 é ignorado pelo retry e pelo circuit breaker (não é falha de disponibilidade); a renovação acontece uma vez, por fora.
4. **`RestClient` com `JdkClientHttpRequestFactory`**: cliente HTTP do próprio JDK, sem dependência extra, com timeout de conexão e de leitura.
5. **SDK AWS com `url-connection-client`**: exclui Netty e Apache HTTP (menos dependências e menos CVEs; o `httpcore5` trazia 2 HIGH).
6. **Formatter de log próprio** (`StructuredLogFormatter` do Spring Boot): sem `logstash-logback-encoder`, controle total dos nomes de campo e do mascaramento. *Alternativa*: formato `logstash` nativo (campo `@timestamp`, sem mascaramento). Rejeitada.
7. **Actuator só com `health`** em `/health`, sem detalhes e sem os grupos de probes do Kubernetes.
8. **Base distroless Debian 13 Java 21 `nonroot`** (ADR 006). *Alternativas*: `eclipse-temurin:21-jre-alpine` (tem shell e apk); distroless Debian 12 (zlib com CVE CRITICAL sem correção no Debian 12); jlink com JRE customizada (menor, mas mais complexa de manter). Rejeitadas.

### Recursos AWS pagos e a variável que os controla

| Recurso | Variável |
|---|---|
| Chamadas `GetSecretValue` | `TOKEN_CACHE_TTL` (maior TTL, menos chamadas) |

## Risks / Trade-offs

- [Formato do segredo] → o valor é o token em texto puro; documentado em `docs/token-rotation.md`.
- [Retry multiplica carga no parceiro em incidente] → no máximo 3 tentativas, backoff com jitter e circuit breaker que corta as chamadas.
- [Imagem JVM grande, 220 MB] → camadas separadas deixam só a camada `application` (~100 KB) mudar a cada commit.
- [2 HIGH sem correção na base (libexpat1, libuuid1)] → nenhum é usado pela JVM no caminho da requisição; o CI reporta HIGH e falha só em CRITICAL; o Dependabot atualiza o digest.

## Migration Plan

Nada publicado ainda. A imagem é publicada no ECR pela Mudança 04.

## Open Questions

- Cabeçalho, esquema, método e formato de resposta do parceiro: ver `docs/open-questions.md`.
