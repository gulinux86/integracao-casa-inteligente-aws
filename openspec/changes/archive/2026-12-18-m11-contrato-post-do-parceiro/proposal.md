## Why

O primeiro smoke test com o token real (2026-12-18) recebeu HTTP 500 do parceiro nas 3 tentativas. A documentação do parceiro, conferida pelo usuário no portal, mostra que o endpoint `listar-dispositivos/v1` é `POST` com corpo JSON de paginação (`tamanhoPagina`, `pagina`, `origem`), e não `GET` sem corpo, que era o padrão seguro adotado enquanto o contrato era desconhecido. A mesma documentação confirma o cabeçalho `Authorization: Bearer` e informa que o token dura no máximo 2 horas.

## What Changes

- Método padrão do cliente do parceiro passa a ser `POST` (aplicação e variáveis `upstream_method` do Terraform em dev e prod).
- Nova configuração `UPSTREAM_BODY`: corpo JSON enviado sem alteração com `Content-Type: application/json`; padrão `{"tamanhoPagina":20,"pagina":1,"origem":"todos"}`. Vazio não envia corpo.
- Nova configuração `UPSTREAM_RETRYABLE` (padrão `true`): a listagem só consulta dados, então o retry continua valendo mesmo em `POST`. Sem valor, o retry segue a regra por método idempotente.
- Stubs do WireMock e testes de integração passam a usar `POST` e verificam o corpo e o `Content-Type` enviados.
- `docs/open-questions.md` (itens 3, 4, 5 e 11), `docs/token-rotation.md`, `service/README.md` e o post-mortem simulado atualizados com o contrato confirmado e a validade de 2 horas do token.

## Capabilities

### New Capabilities

Nenhuma.

### Modified Capabilities

- `partner-devices-api`: método padrão `POST`, corpo JSON configurável e retry controlado por configuração explícita.

## Impact

- Código: `PartnerProperties`, `PartnerClient`, `application.yml`, testes.
- Terraform: padrão de `upstream_method` em `infra/envs/{dev,prod}`; a task definition muda (variável de ambiente), sem recurso pago novo. Custo inalterado.
- Rollback: reverter o PR e rodar o `terraform-deploy`; ou, sem novo build, voltar só o método com `upstream_method = "GET"`.
- Fora do escopo: renovação automática do token pelo endpoint `/autenticacao/renovarToken`, cujo contrato ainda não foi verificado (item 11 das questões em aberto).
