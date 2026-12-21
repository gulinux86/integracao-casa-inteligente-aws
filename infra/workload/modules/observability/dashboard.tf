locals {
  lb = var.alb_arn_suffix
  tg = var.target_group_arn_suffix
  ns = local.namespace

  widgets = [
    {
      type = "text", x = 0, y = 0, width = 24, height = 2
      properties = {
        markdown = "## ${var.name_prefix}: SLIs de /dispositivos\nSLO proposto: **${var.slo_availability_target}%** de disponibilidade em 30 dias e p95 < ${var.p95_latency_threshold_seconds}s ([docs/slo.md](${replace(var.runbook_url, "runbook.md", "slo.md")})). Alarmes apontam para o [runbook](${var.runbook_url})."
      }
    },
    {
      type = "metric", x = 0, y = 2, width = 8, height = 6
      properties = {
        title  = "Disponibilidade /dispositivos (% não-5xx, aplicação)"
        region = local.region
        view   = "timeSeries"
        stat   = "Sum"
        period = 300
        yAxis  = { left = { min = 90, max = 100 } }
        metrics = [
          [{ expression = "IF(req > 0, 100 * (req - FILL(err, 0)) / req, 100)", label = "Disponibilidade %", id = "avail" }],
          [local.ns, "DevicesRequests", { id = "req", visible = false }],
          [local.ns, "DevicesErrors", { id = "err", visible = false }],
        ]
        annotations = { horizontal = [{ value = var.slo_availability_target, label = "SLO" }] }
      }
    },
    {
      type = "metric", x = 8, y = 2, width = 8, height = 6
      properties = {
        title  = "Latência do target (ALB) p50 / p95 / p99"
        region = local.region
        view   = "timeSeries"
        period = 60
        metrics = [
          ["AWS/ApplicationELB", "TargetResponseTime", "LoadBalancer", local.lb, "TargetGroup", local.tg, { stat = "p50", label = "p50" }],
          ["...", { stat = "p95", label = "p95" }],
          ["...", { stat = "p99", label = "p99" }],
        ]
        annotations = { horizontal = [{ value = var.p95_latency_threshold_seconds, label = "alarme p95" }] }
      }
    },
    {
      type = "metric", x = 16, y = 2, width = 8, height = 6
      properties = {
        title  = "Disponibilidade do ALB (% não-5xx, inclui 5xx do próprio ALB)"
        region = local.region
        view   = "timeSeries"
        stat   = "Sum"
        period = 300
        metrics = [
          [{ expression = "IF(r > 0, 100 * (r - FILL(t, 0) - FILL(e, 0)) / r, 100)", label = "Disponibilidade %", id = "a" }],
          ["AWS/ApplicationELB", "RequestCount", "LoadBalancer", local.lb, { id = "r", visible = false }],
          ["AWS/ApplicationELB", "HTTPCode_Target_5XX_Count", "LoadBalancer", local.lb, "TargetGroup", local.tg, { id = "t", visible = false }],
          ["AWS/ApplicationELB", "HTTPCode_ELB_5XX_Count", "LoadBalancer", local.lb, { id = "e", visible = false }],
        ]
      }
    },
    {
      type = "metric", x = 0, y = 8, width = 8, height = 6
      properties = {
        title  = "Parceiro: taxa de falha e circuit breaker"
        region = local.region
        view   = "timeSeries"
        stat   = "Sum"
        period = 300
        metrics = [
          [{ expression = "IF(req > 0, 100 * FILL(fail, 0) / req, 0)", label = "% requisições com falha do parceiro", id = "rate" }],
          [local.ns, "DevicesRequests", { id = "req", visible = false }],
          [local.ns, "UpstreamFailures", { id = "fail", label = "Falhas (após retries)" }],
          [local.ns, "CircuitOpen", { label = "Circuit breaker aberto/rejeições" }],
        ]
      }
    },
    {
      type = "metric", x = 8, y = 8, width = 8, height = 6
      properties = {
        title  = "Token: falhas de autenticação e leitura do segredo"
        region = local.region
        view   = "timeSeries"
        stat   = "Sum"
        period = 300
        metrics = [
          [local.ns, "UpstreamUnauthorized", { label = "401/403 após releitura (token expirado)" }],
          [local.ns, "SecretAccessFailures", { label = "Falha ao ler o segredo" }],
        ]
      }
    },
    {
      type = "metric", x = 16, y = 8, width = 8, height = 6
      properties = {
        title  = "Latência do parceiro e de /dispositivos (aplicação, ms)"
        region = local.region
        view   = "timeSeries"
        period = 60
        metrics = [
          [local.ns, "UpstreamLatency", { stat = "p95", label = "parceiro p95" }],
          [local.ns, "DevicesLatency", { stat = "p95", label = "/dispositivos p95" }],
          [local.ns, "DevicesLatency", { stat = "p50", label = "/dispositivos p50" }],
        ]
      }
    },
    {
      type = "metric", x = 0, y = 14, width = 8, height = 6
      properties = {
        title  = "Tasks: desejadas x rodando x saudáveis"
        region = local.region
        view   = "timeSeries"
        period = 60
        metrics = [
          ["ECS/ContainerInsights", "DesiredTaskCount", "ClusterName", var.ecs_cluster_name, "ServiceName", var.ecs_service_name, { stat = "Average", label = "desejadas" }],
          ["ECS/ContainerInsights", "RunningTaskCount", "ClusterName", var.ecs_cluster_name, "ServiceName", var.ecs_service_name, { stat = "Average", label = "rodando" }],
          ["AWS/ApplicationELB", "HealthyHostCount", "LoadBalancer", local.lb, "TargetGroup", local.tg, { stat = "Minimum", label = "saudáveis (ALB)" }],
          ["AWS/ApplicationELB", "UnHealthyHostCount", "LoadBalancer", local.lb, "TargetGroup", local.tg, { stat = "Maximum", label = "não saudáveis (ALB)" }],
        ]
      }
    },
    {
      type = "metric", x = 8, y = 14, width = 8, height = 6
      properties = {
        title  = "CPU e memória do service (%)"
        region = local.region
        view   = "timeSeries"
        period = 60
        yAxis  = { left = { min = 0, max = 100 } }
        metrics = [
          ["AWS/ECS", "CPUUtilization", "ClusterName", var.ecs_cluster_name, "ServiceName", var.ecs_service_name, { stat = "Average", label = "CPU média" }],
          ["AWS/ECS", "MemoryUtilization", "ClusterName", var.ecs_cluster_name, "ServiceName", var.ecs_service_name, { stat = "Average", label = "Memória média" }],
          ["AWS/ECS", "MemoryUtilization", "ClusterName", var.ecs_cluster_name, "ServiceName", var.ecs_service_name, { stat = "Maximum", label = "Memória máxima" }],
        ]
      }
    },
    {
      type = "alarm", x = 16, y = 14, width = 8, height = 6
      properties = {
        title = "Alarmes"
        alarms = concat(
          [
            aws_cloudwatch_metric_alarm.alb_5xx_rate.arn,
            aws_cloudwatch_metric_alarm.latency_p95.arn,
            aws_cloudwatch_metric_alarm.upstream_unauthorized.arn,
            aws_cloudwatch_metric_alarm.circuit_open.arn,
            aws_cloudwatch_metric_alarm.secret_access.arn,
            aws_cloudwatch_metric_alarm.tasks_below_desired.arn,
            aws_cloudwatch_metric_alarm.unhealthy_hosts.arn,
          ],
          [aws_cloudwatch_composite_alarm.burn_fast.arn, aws_cloudwatch_composite_alarm.burn_slow.arn],
        )
      }
    },
    {
      type = "log", x = 0, y = 20, width = 24, height = 6
      properties = {
        title  = "Eventos de falha recentes (Logs Insights)"
        region = local.region
        view   = "table"
        query  = "SOURCE '${var.log_group_name}' | fields @timestamp, level, event, upstreamStatus, upstreamLatencyMs, requestId, message | filter event in ['upstream_failure', 'upstream_unauthorized', 'circuit_open', 'secret_access_failure', 'upstream_timeout'] | sort @timestamp desc | limit 50"
      }
    },
  ]
}

resource "aws_cloudwatch_dashboard" "this" {
  dashboard_name = "${var.name_prefix}-slis"
  dashboard_body = jsonencode({ widgets = local.widgets })
}
