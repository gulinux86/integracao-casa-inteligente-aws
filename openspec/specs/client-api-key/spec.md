# client-api-key Specification

## Purpose
TBD - created by archiving change m06-hardening-e-extras. Update Purpose after archive.
## Requirements
### Requirement: API key em /dispositivos
Com `api-key.required = true`, o serviço DEVE (SHALL) exigir `X-API-Key` em `/dispositivos`, comparar com o valor do segredo em tempo constante e responder 401 com corpo de problema sem detalhes quando a chave faltar ou estiver errada, sem chamar o parceiro. `/health` NÃO exige a chave.

#### Scenario: Sem chave
- **WHEN** um cliente chama `/dispositivos` sem `X-API-Key`
- **THEN** recebe 401 e o parceiro não é chamado

#### Scenario: Chave errada não vai para o log
- **WHEN** um cliente envia uma chave errada
- **THEN** recebe 401 e o log tem `event=client_unauthorized` sem o valor enviado

#### Scenario: Health check do ALB
- **WHEN** o ALB chama `/health` sem chave
- **THEN** recebe 200

### Requirement: Chave guardada como segredo
A chave DEVE (SHALL) ficar num segredo próprio do Secrets Manager, criado sem valor pelo Terraform e lido em runtime pela task role; a aplicação não sobe com `api-key.required = true` sem `API_KEY_SECRET_ID`.

#### Scenario: Configuração incompleta
- **WHEN** o serviço sobe exigindo a chave mas sem o ID do segredo
- **THEN** a inicialização falha com mensagem explícita

