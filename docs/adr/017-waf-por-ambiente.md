# ADR 017: AWS WAF ligado por variável (prod sim, dev não)

- Status: aceito
- Data: 2026-12-17

## Contexto

O RT08 pede WAF com rate limiting no endpoint público. O WAF tem custo fixo por Web ACL e por regra, mais um valor por milhão de requisições.

## Decisão

Módulo `waf` com `AWSManagedRulesCommonRuleSet`, `AWSManagedRulesKnownBadInputsRuleSet` e uma regra baseada em taxa (300 requisições por IP em 5 minutos, resposta 429 com `Retry-After`), logs com `x-api-key` e `authorization` redigidos. Controlado por `enable_waf`: `true` no prod, `false` no dev.

## Alternativas consideradas

- **WAF também no dev**: custo fixo mensal num ambiente sem tráfego real. Ligar no dev é trocar uma variável para testar regras antes do prod.
- **Shield Advanced**: proteção DDoS gerenciada com custo mensal alto; desproporcional. Rejeitada.
- **Rate limiting só na aplicação**: não protege contra volume que já consome tasks e ALB. Rejeitada como única camada.

## Consequências

- No dev, o endpoint só tem a API key e o circuit breaker como proteção.
- Regras gerenciadas podem bloquear requisições legítimas (falso positivo): as métricas por regra e as requisições amostradas ficam no console do WAF; a regra pode ir para modo `count` com `override_action`.
