# Módulo `waf`

AWS WAF regional associado ao ALB (RT08), ligado por `enable_waf` na raiz do ambiente (dev `false` por custo, prod `true`).

- `AWSManagedRulesCommonRuleSet` (OWASP comum) e `AWSManagedRulesKnownBadInputsRuleSet` (inclui Log4Shell e padrões de exploração conhecidos).
- Regra baseada em taxa: mais de `rate_limit_per_5min` requisições por IP em 5 minutos → 429 com corpo de problema e `Retry-After: 300`.
- Logs em `aws-waf-logs-<name_prefix>` com retenção e com os cabeçalhos `x-api-key` e `authorization` **redigidos**.

Entradas: `name_prefix`, `alb_arn`, `rate_limit_per_5min` (300), `log_retention_days` (14). Saídas: `web_acl_arn`, `web_acl_name`.
