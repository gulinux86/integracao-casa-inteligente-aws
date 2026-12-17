## 1. Serviço

- [x] 1.1 Projeto Maven com Spring Boot 4.0.11, Resilience4j 2.4.0 e AWS SDK 2.61.2. Verificação: `cd service && mvn -B -q compile`
- [x] 1.2 `PartnerProperties`/`TokenProperties` e cliente HTTP com timeouts. Verificação: `mvn -B test -Dtest=ProblemHandlerTest`
- [x] 1.3 `SecretsManagerTokenProvider` com cache, `EnvTokenProvider` só no profile local. Verificação: `mvn -B test -Dtest=SecretsManagerTokenProviderTest,TokenSourceGuardTest`
- [x] 1.4 `PartnerClient` com retry, circuit breaker e renovação após 401; `DevicesController`; `ProblemHandler`. Verificação: `mvn -B test -Dtest=PartnerIntegrationTest`
- [x] 1.5 Formatter JSON com mascaramento e `RequestIdFilter`. Verificação: `mvn -B test -Dtest=MaskingJsonFormatterTest`
- [x] 1.6 Cobertura mínima de 70% de linhas no JaCoCo. Verificação: `mvn -B verify`

## 2. Contêiner e ambiente local

- [x] 2.1 Dockerfile multi-stage distroless, não-root, jar em camadas. Verificação: `docker build -t svc:test service && trivy image --severity CRITICAL --exit-code 1 svc:test`
- [x] 2.2 Stubs do WireMock e `docker-compose.yml` com restrições iguais às do ECS. Verificação: `docker compose up -d && curl localhost:8080/health && curl localhost:8080/dispositivos`

## 3. Documentação

- [x] 3.1 ADR 005 (resiliência e versão do Spring Boot) e ADR 006 (imagem base); `service/README.md` com o tamanho da imagem. Verificação: `ls docs/adr/005-* docs/adr/006-*`
- [x] 3.2 Itens da regra 4 em `docs/open-questions.md`. Verificação: `grep -c UPSTREAM_AUTH_HEADER docs/open-questions.md`
