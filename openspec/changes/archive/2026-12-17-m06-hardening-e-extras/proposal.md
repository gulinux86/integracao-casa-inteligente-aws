## Why

Com os Níveis 1 e 2 verificados (Mudanças 01 a 05), sobra tempo para o Nível 3: proteger o endpoint público e revisar o endurecimento. Cada opcional não feito precisa de um ADR com o motivo e o próximo passo.

Requisitos do case cobertos: **RT08** (WAF com rate limiting e API key). **RT07** (blue/green) avaliado e registrado como não implementado (ADR 018).

## What Changes

- Módulo `waf` (regras gerenciadas da AWS, limite por IP com 429, logs com cabeçalhos redigidos), ligado por `enable_waf` (prod `true`, dev `false`).
- Segundo segredo (`api-key`) no módulo `secrets`; task role lê os dois segredos; variáveis `API_KEY_REQUIRED`/`API_KEY_SECRET_ID` na task.
- Serviço: `ApiKeyFilter` em `/dispositivos` com comparação em tempo constante, 401 sem detalhes, `/health` livre.
- Política de deploy do bootstrap: ações de entrega de logs do WAF.
- `docs/ARCHITECTURE.md`: tabela de endurecimento e modelo de ameaças. ADRs 016, 017 e 018.

## Capabilities

### New Capabilities
- `public-endpoint-protection`: WAF com regras gerenciadas e limite de taxa.
- `client-api-key`: autenticação de clientes por API key guardada no Secrets Manager.
- `deploy-strategy-blue-green`: decisão registrada de não adotar CodeDeploy agora, com o caminho.

### Modified Capabilities
- Nenhuma.

## Impact

- **Custo** (estimativa em `docs/custo-finops.md`): WAF no prod (Web ACL + 3 regras/mês + por milhão de requisições + logs); um segredo a mais por ambiente (Secrets Manager por segredo/mês). Variáveis: `enable_waf`, `require_api_key`.
- **Rollback**: `enable_waf = false` remove o WAF; `require_api_key = false` remove o segredo e desliga a exigência na aplicação (a task recebe `API_KEY_REQUIRED=false`).
- **Breaking** para clientes: com `require_api_key = true`, chamadas a `/dispositivos` sem `X-API-Key` passam a receber 401.
