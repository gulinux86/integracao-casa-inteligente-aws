# partner-token Specification

## Purpose
Leitura do token do parceiro em tempo de execução no Secrets Manager, com cache curto e renovação após 401.
## Requirements
### Requirement: Token lido em tempo de execução
O serviço DEVE (SHALL) ler o token do AWS Secrets Manager pelo AWS SDK, com a cadeia padrão de credenciais (task role do ECS), usando o nome em `TOKEN_SECRET_ID`, e guardar o valor em cache por `TOKEN_CACHE_TTL` (padrão 300 s).

#### Scenario: Cache dentro do TTL
- **WHEN** duas requisições acontecem com menos de 300 s de diferença
- **THEN** o Secrets Manager é consultado uma única vez

#### Scenario: Token trocado sem deploy
- **WHEN** o operador grava um novo valor no segredo
- **THEN** o serviço passa a usá-lo em no máximo um TTL, sem novo deploy

### Requirement: Renovação única após 401
Ao receber 401 ou 403 do parceiro, o serviço DEVE (SHALL) invalidar o cache, reler o segredo uma vez e repetir a chamada uma vez; se a resposta continuar 401/403, registra `event=upstream_unauthorized` e responde 502.

#### Scenario: Token renovado resolve
- **WHEN** o primeiro token recebe 401 e o token relido recebe 200
- **THEN** o cliente recebe 200

### Requirement: Fonte de token por variável só no profile local
O serviço DEVE (SHALL) aceitar `TOKEN_SOURCE=env` apenas com o profile `local` e falhar na inicialização em qualquer outro caso.

#### Scenario: Variável de ambiente em produção
- **WHEN** o serviço sobe com `TOKEN_SOURCE=env` e profile `prod`
- **THEN** a inicialização falha com erro explícito

### Requirement: Falha ao ler o segredo
Se a leitura do segredo falhar (por exemplo `AccessDeniedException` ou segredo sem valor), o serviço DEVE (SHALL) registrar `event=secret_access_failure` com o tipo do erro, sem o valor, e responder 503.

#### Scenario: Role sem permissão
- **WHEN** a task role não pode ler o segredo
- **THEN** `/dispositivos` responde 503 `credential-unavailable` e o log mostra `errorType` sem dados do segredo

