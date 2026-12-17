## Context

A aplicação já escreve logs JSON com `event`, `upstreamStatus`, `upstreamLatencyMs`, `status`, `path` e `durationMs` (Mudança 02). O ALB e o ECS publicam métricas nativas; o Container Insights publica contagem de tasks (Mudança 03).

## Goals / Non-Goals

**Goals:** alarmes acionáveis com link para o runbook; SLIs medidos do ponto de vista do usuário; padrões de log testados automaticamente.

**Non-Goals:** tracing (ADR 014); canário sintético; on-call/paging além de e-mail.

## Decisions

1. **Metric filters em vez de PutMetricData ou EMF** (ADR 015).
2. **Definições num JSON lido pelo Terraform (`jsondecode(file())`) e pelo script de teste**: uma fonte só, impossível divergir.
3. **SLI de disponibilidade pela aplicação, com painel complementar do ALB**: a aplicação sabe o caminho (`/dispositivos`), o ALB vê os 5xx que a aplicação não vê.
4. **Burn rate com alarmes compostos** (longa E curta). *Alternativa*: CloudWatch Application Signals SLO (gerenciado, mas exige o agente de instrumentação, que é o mesmo do tracing adiado). Rejeitada por ora.
5. **SNS sem criptografia**: o CloudWatch não publica em tópico com a chave `aws/sns`; CMK dedicada não se paga para mensagens sem dado sensível (registrado em `docs/checkov-findings.md`).
6. **Limiares**: 5% de 5xx em 3 de 5 minutos; p95 > 2 s em 3 de 5 minutos; contadores de evento > 0 (token, circuito, segredo) porque um único evento já é acionável.

### Recursos AWS pagos e a variável que os controla

| Recurso | Variável |
|---|---|
| Alarmes (7 + 4 de burn rate + 2 compostos) | módulo inteiro; `burn_rate_min_requests` não muda custo |
| Dashboard | módulo inteiro |
| Métricas customizadas (8) | `metric-filters.json` |
| Assinatura de e-mail SNS | `alarm_email` |

## Risks / Trade-offs

- [Alarmes de 1 h/6 h avaliam janelas fechadas] → aproximação documentada em `docs/slo.md`.
- [E-mail como único canal] → suficiente para o case; integração com Slack/PagerDuty via SNS é uma assinatura a mais.
- [Mudança no formato do log quebra métricas] → script no CI.

## Migration Plan

Aplicado junto com o ambiente; confirmar a assinatura do e-mail. Rollback: ver proposal.

## Open Questions

- SLA do parceiro (define se 99,5% é alcançável).
