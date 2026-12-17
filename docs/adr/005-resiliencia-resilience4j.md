# ADR 005: Resilience4j e versão do Spring Boot

- Status: aceito
- Data: 2026-12-17

## Contexto

O serviço precisa de timeout, retry com backoff exponencial e jitter, e circuit breaker na chamada ao parceiro, com a configuração no `application.yml`. Uma única biblioteca deve cobrir tudo.

## Decisão

**Resilience4j 2.4.0** (`resilience4j-spring-boot4`) com **Spring Boot 4.0.11**.

- Versões verificadas no Maven Central em 2026-12-17: Spring Boot mais recente 4.2.0; `resilience4j-spring-boot4` só tem a 2.4.0, cujo POM declara `spring-boot-autoconfigure` 4.0.0 e `spring-core` 7.0.2. A linha 4.0 é, portanto, a mais recente com compatibilidade declarada. A 4.0.11 é o último patch dessa linha.
- Timeouts ficam no cliente HTTP (`JdkClientHttpRequestFactory`), não no `TimeLimiter`, para não precisar de chamadas assíncronas.
- Decorators aplicados em código (retry por fora do circuit breaker), com instâncias e limiares no `application.yml`.

## Alternativas consideradas

- **Spring Boot 4.2 com Resilience4j 2.4.0**: provavelmente funciona, mas sem compatibilidade declarada; um erro de autoconfiguração apareceria só em runtime. Rejeitada. O Dependabot propõe a subida quando sair um starter compatível.
- **Spring Retry + Spring Cloud Circuit Breaker**: duas bibliotecas e uma abstração a mais, e o Spring Retry está em modo de manutenção. Rejeitada.
- **Failsafe**: API boa, mas sem configuração via `application.yml`. Rejeitada.
- **Anotações `@Retry`/`@CircuitBreaker`**: exigem AOP e escondem a ordem dos decorators. Rejeitada.

## Consequências

- O suporte OSS da linha 4.0 do Spring Boot termina antes do da 4.2; subir de linha é uma tarefa de manutenção acompanhada pelo Dependabot.
- O retry e o circuit breaker publicam eventos que viram logs (`upstream_retry`, `circuit_open`) e, pelos metric filters, métricas no CloudWatch.
