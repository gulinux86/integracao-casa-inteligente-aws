## Why

O case pede logs estruturados no CloudWatch, métricas, alarmes úteis, dashboard com SLIs e uma proposta de SLO, e o serviço precisa estar pronto para incidentes (token expirado, parceiro fora, deploy ruim).

Requisitos do case cobertos: **RT05** (logs, métricas, alarme), **RT09** (dashboard, SLIs, SLO), **RT06** (health e tasks), sinais do **RT10** (circuit breaker, falhas do parceiro).

## What Changes

- Módulo `observability`: metric filters (definidos num JSON compartilhado), SNS com e-mail opcional, 7 alarmes com link para o runbook, 2 alarmes compostos de burn rate, dashboard de SLIs.
- Raízes `dev` e `prod` chamam o módulo.
- `scripts/check_metric_filters.py` + Surefire gravando a saída dos testes: prova no CI que os logs reais casam com os padrões.
- `docs/slo.md`; ADRs 014 (tracing adiado) e 015 (métricas via metric filters).

## Capabilities

### New Capabilities
- `log-metrics`: métricas derivadas dos logs JSON e teste dos padrões.
- `alarms`: alarmes operacionais e de SLO com notificação.
- `sli-dashboard-slo`: dashboard de SLIs e proposta de SLO com política de error budget.

### Modified Capabilities
- Nenhuma.

## Impact

- **Custo** (estimativa, detalhado em `docs/custo-finops.md`): alarmes padrão e de metric math (por métrica consultada), 2 alarmes compostos, 1 dashboard, métricas customizadas dos metric filters (8 por ambiente), SNS por e-mail (dentro do nível gratuito para este volume).
- **Rollback**: remover o bloco `module "observability"` e aplicar; nenhum outro recurso depende dele.
