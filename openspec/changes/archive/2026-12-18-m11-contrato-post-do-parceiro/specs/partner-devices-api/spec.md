## MODIFIED Requirements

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
