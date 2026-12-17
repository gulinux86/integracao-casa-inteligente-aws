## Context

As roles OIDC já existem (Mudança 01): `plan` aceita só `pull_request`; `deploy` aceita só `refs/heads/main` e o environment `production`. Os workflows apenas as assumem.

## Goals / Non-Goals

**Goals:** pipeline confiável e demonstrável sem custo (`APPLY_ENABLED`), aprovação humana antes de alterar a AWS, rollback automático.

**Non-Goals:** deploy no prod (só o dev é aplicado); promoção de imagem entre contas; blue/green (Mudança 06).

## Decisions

1. **`deploy.yml` chama o `ci.yml` como workflow reutilizável**: o mesmo quality gate do PR roda antes de qualquer push para o ECR, sem duplicar YAML. *Alternativa*: `workflow_run` disparado pelo CI (mais difícil de rastrear e de passar o SHA). Rejeitada.
2. **Plan salvo como artefato e aplicado depois da aprovação**: o que o revisor viu é o que roda; se o state mudou, o Terraform recusa o plan velho. *Alternativa*: `apply -auto-approve` (rejeitada).
3. **Plan do PR com `image_tag` = SHA da base**: a imagem do PR ainda não existe; a da base é a que está em produção, então o plan mostra só mudanças de infraestrutura.
4. **Scanners por imagem fixada por digest** (ADR 013).
5. **Rollback no workflow além do circuit breaker** (ADR 012): cobre falhas que o circuit breaker não vê (smoke test).
6. **Concorrência**: `deploy-dev` sem cancelamento; PRs cancelam execuções antigas do mesmo PR.

### Recursos AWS pagos e a variável que os controla

| Recurso | Variável |
|---|---|
| Todos os recursos do dev (criados pelo apply) | `APPLY_ENABLED` |

## Risks / Trade-offs

- [Primeiro deploy sem repositório ECR] → o job falha com mensagem que aponta "Como subir" em `docs/ARCHITECTURE.md`.
- [State diverge após rollback pelo workflow] → próximo deploy reconcilia; documentado no runbook.
- [Aprovador único em conta pessoal] → "Prevent self-review" só faz sentido com dois revisores; registrado no checklist.

## Migration Plan

Configurar as variáveis e o checklist do GitHub; deixar `APPLY_ENABLED=false` até o primeiro apply manual do dev.

## Open Questions

- Nenhuma.
