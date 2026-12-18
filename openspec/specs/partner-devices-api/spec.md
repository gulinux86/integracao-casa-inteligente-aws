# partner-devices-api Specification

## Purpose
Endpoints `/dispositivos` e `/health`, mapeamento de falhas do parceiro e proteções de resiliência (timeouts, retry, circuit breaker).
## Requirements
### Requirement: Listagem de dispositivos sem alteração
`GET /dispositivos` DEVE (SHALL) chamar o endpoint configurado do parceiro com o método (`UPSTREAM_METHOD`, padrão `POST`), o corpo JSON (`UPSTREAM_BODY`, padrão `{"tamanhoPagina":20,"pagina":1,"origem":"todos"}`, enviado sem alteração com `Content-Type: application/json`; vazio não envia corpo) e o cabeçalho de autenticação (`UPSTREAM_AUTH_HEADER`, padrão `Authorization`; `UPSTREAM_AUTH_SCHEME`, padrão `Bearer`) configurados, e devolver o corpo e o content type do parceiro sem alteração.

#### Scenario: Parceiro responde 200
- **WHEN** o parceiro responde 200 com um JSON
- **THEN** o serviço responde 200 com exatamente o mesmo corpo

#### Scenario: Lista vazia
- **WHEN** o parceiro responde 200 com `[]`
- **THEN** o serviço responde 200 com `[]`

#### Scenario: Corpo e cabeçalhos enviados ao parceiro
- **WHEN** o serviço chama o parceiro com a configuração padrão
- **THEN** a requisição é `POST` com `Authorization: Bearer <token>`, `Content-Type: application/json` e o corpo `{"tamanhoPagina":20,"pagina":1,"origem":"todos"}`

### Requirement: Mapeamento de falhas do parceiro
O serviço DEVE (SHALL) responder 503 com corpo `application/problem+json` e cabeçalho `Retry-After` quando o parceiro exceder o timeout, responder 5xx ou o circuit breaker estiver aberto, e 502 com problem details quando o parceiro responder 401, 403 ou outro 4xx. Nenhum corpo de erro inclui token, cabeçalho ou mensagem de exceção.

#### Scenario: 5xx do parceiro
- **WHEN** o parceiro responde 500 em todas as tentativas
- **THEN** o serviço responde 503 com `Retry-After: 30`

#### Scenario: Credencial recusada
- **WHEN** o parceiro responde 401 mesmo depois da releitura do token
- **THEN** o serviço responde 502 com `type` terminando em `upstream-auth-failed` e sem o token no corpo

### Requirement: Timeouts, retry e circuit breaker
O cliente do parceiro DEVE (SHALL) ter timeout de conexão (padrão 2 s) e de leitura (padrão 5 s); retry com backoff exponencial e jitter, no máximo 3 tentativas, só para chamadas idempotentes e só em timeout ou 5xx, nunca em 4xx; e circuit breaker configurável no `application.yml`. Uma chamada é idempotente quando `UPSTREAM_RETRYABLE` diz que é (padrão `true`, porque a listagem só consulta dados) ou, sem esse valor, quando o método é idempotente pela RFC 9110.

#### Scenario: Retry em 5xx
- **WHEN** o parceiro responde 500
- **THEN** o serviço faz exatamente 3 chamadas antes de desistir

#### Scenario: Sem retry em 4xx
- **WHEN** o parceiro responde 404
- **THEN** o serviço faz exatamente 1 chamada

#### Scenario: POST sem marcação de repetível
- **WHEN** o método é `POST` e `UPSTREAM_RETRYABLE` não tem valor
- **THEN** a chamada não tem retry

#### Scenario: Circuito aberto
- **WHEN** a janela do circuit breaker está cheia de falhas
- **THEN** as próximas requisições recebem 503 sem chamar o parceiro e um log `event=circuit_open` é emitido

### Requirement: Health check independente do parceiro
`GET /health` DEVE (SHALL) responder 200 `{"status":"UP"}` sem chamar o parceiro nem ler o token.

#### Scenario: Parceiro fora do ar
- **WHEN** o parceiro está indisponível
- **THEN** `/health` continua respondendo 200 e o ALB não derruba tasks saudáveis

