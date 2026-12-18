## 1. Serviço

- [x] 1.1 `PartnerProperties` com `body` e `retryable`, método padrão `POST`
- [x] 1.2 `PartnerClient` envia o corpo com `Content-Type: application/json` quando configurado
- [x] 1.3 `application.yml` com `UPSTREAM_METHOD=POST`, `UPSTREAM_BODY` e `UPSTREAM_RETRYABLE`
- [x] 1.4 Testes de integração e stubs do WireMock em `POST`; teste do corpo enviado; testes unitários de `PartnerProperties`

## 2. Infraestrutura e documentação

- [x] 2.1 `upstream_method` com padrão `POST` em dev e prod
- [x] 2.2 `docs/open-questions.md`, `docs/token-rotation.md`, `service/README.md` e post-mortem simulado atualizados

## 3. Verificação

- [x] 3.1 `mvn verify` verde
- [x] 3.2 `terraform validate` em dev e prod
