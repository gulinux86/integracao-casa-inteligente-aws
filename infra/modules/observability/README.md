# Módulo `observability`

Transforma os logs JSON da aplicação em métricas, alarma e mostra os SLIs.

- **Metric filters** definidos em [`metric-filters.json`](metric-filters.json) (a mesma fonte é usada por `scripts/check_metric_filters.py` para provar que as linhas de log reais casam com os padrões): `UpstreamFailures`, `UpstreamUnauthorized`, `CircuitOpen`, `SecretAccessFailures`, `DevicesRequests`, `DevicesErrors`, `DevicesLatency`, `UpstreamLatency`, no namespace `CasaInteligente/<env>`.
- **SNS** `<name_prefix>-alarms` com assinatura de e-mail opcional (`alarm_email`; a AWS envia um e-mail de confirmação).
- **Alarmes** (descrição com link para a seção do runbook): taxa de 5xx do ALB (metric math), p95 do `TargetResponseTime`, `UpstreamUnauthorized > 0` (token expirado), `CircuitOpen > 0`, `SecretAccessFailures > 0`, tasks rodando abaixo das desejadas (Container Insights), hosts não saudáveis, e dois alarmes compostos de burn rate do SLO (14,4x em 1h e 5min; 6x em 6h e 30min).
- **Dashboard** `<name_prefix>-slis`: disponibilidade de `/dispositivos` (aplicação) e do ALB, latência p50/p95/p99, taxa de falha do parceiro, falhas de token, tasks, CPU, memória, estado dos alarmes e eventos recentes.

`treat_missing_data`: `notBreaching` para métricas de erro (sem tráfego não há erro); `breaching` para tasks abaixo do desejado (se o Container Insights parar de publicar, isso também é um problema).
