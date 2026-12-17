## Context

Endpoint público via ALB, sem domínio (HTTP). O token do parceiro já é protegido; falta autenticar quem chama `/dispositivos` e limitar abuso.

## Goals / Non-Goals

**Goals:** autenticação simples de clientes sem segredo no Terraform; proteção de borda no prod; endurecimento revisado e documentado.

**Non-Goals:** IdP/OAuth (evolução no ADR 016); blue/green (ADR 018); tracing (ADR 014).

## Decisions

1. **API key na aplicação** (ADR 016). *Alternativas*: API Gateway com usage plans; Cognito/JWT; mTLS. Rejeitadas pelo custo de arquitetura no case.
2. **Comparação por digest SHA-256 + `MessageDigest.isEqual`**: tempo independente do conteúdo e do tamanho do valor enviado.
3. **Filtro com `ObjectProvider<ApiKeySource>`**: a fonte da chave é substituível nos testes e o cliente do Secrets Manager é `@Lazy` (só criado quando usado).
4. **WAF por variável** (ADR 017), com logs redigidos.
5. **Blue/green não feito** (ADR 018).
6. **`no-new-privileges`**: indisponível no Fargate; mitigado por não-root + sem capabilities + distroless (tabela em `docs/ARCHITECTURE.md`).

### Recursos AWS pagos e a variável que os controla

| Recurso | Variável |
|---|---|
| Web ACL, regras, requisições e logs do WAF | `enable_waf` |
| Segredo da API key | `require_api_key` |

## Risks / Trade-offs

- [Falso positivo das regras gerenciadas] → métricas por regra; `override_action { count {} }` para observar antes de bloquear.
- [Chave compartilhada vaza] → troca documentada; cache de 5 min limita a janela; JWT como evolução.
- [Chave em HTTP sem domínio] → ADR 009; `certificate_arn` resolve.

## Migration Plan

Aplicar; cadastrar a API key (`docs/token-rotation.md`); distribuir aos clientes. Rollback: ver proposal.

## Open Questions

- Quem são os clientes de `/dispositivos` e como recebem a chave (processo do time).
