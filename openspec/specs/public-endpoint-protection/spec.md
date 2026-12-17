# public-endpoint-protection Specification

## Purpose
Proteção de borda do endpoint público com AWS WAF (regras gerenciadas e limite por IP).
## Requirements
### Requirement: WAF no ALB
Com `enable_waf = true`, o ambiente DEVE (SHALL) associar ao ALB uma Web ACL regional com `AWSManagedRulesCommonRuleSet`, `AWSManagedRulesKnownBadInputsRuleSet` e uma regra baseada em taxa por IP que responde 429 com `Retry-After`.

#### Scenario: Excesso de requisições de um IP
- **WHEN** um IP passa de `waf_rate_limit_per_5min` requisições em 5 minutos
- **THEN** o WAF responde 429 sem que a requisição chegue às tasks

#### Scenario: Dev sem WAF
- **WHEN** o dev é aplicado com `enable_waf = false`
- **THEN** nenhuma Web ACL é criada

### Requirement: Logs do WAF sem credenciais
Os logs do WAF DEVEM (SHALL) redigir os cabeçalhos `x-api-key` e `authorization`.

#### Scenario: Requisição com chave
- **WHEN** uma requisição com `X-API-Key` é registrada pelo WAF
- **THEN** o valor do cabeçalho aparece redigido no log

