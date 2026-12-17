# treat_missing_data, decidido por alarme:
# - notBreaching: métricas de erro só existem quando há tráfego/eventos; sem dado = sem erro.
# - breaching: tasks abaixo do desejado; se o Container Insights parar de publicar, queremos saber.

resource "aws_cloudwatch_metric_alarm" "alb_5xx_rate" {
  alarm_name          = "${var.name_prefix}-alb-5xx-rate"
  alarm_description   = "Mais de ${var.error_rate_threshold_percent}% das respostas do ALB são 5xx (target + ALB) em 3 de 5 minutos. Runbook: ${local.runbook.alb_errors} e ${local.runbook.upstream}"
  comparison_operator = "GreaterThanThreshold"
  threshold           = var.error_rate_threshold_percent
  evaluation_periods  = 5
  datapoints_to_alarm = 3
  treat_missing_data  = "notBreaching"
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions

  metric_query {
    id          = "rate"
    expression  = "IF(requests > 0, 100 * (FILL(t5xx, 0) + FILL(e5xx, 0)) / requests, 0)"
    label       = "Percentual de 5xx"
    return_data = true
  }
  metric_query {
    id = "requests"
    metric {
      namespace   = "AWS/ApplicationELB"
      metric_name = "RequestCount"
      dimensions  = { LoadBalancer = var.alb_arn_suffix }
      period      = 60
      stat        = "Sum"
    }
  }
  metric_query {
    id = "t5xx"
    metric {
      namespace   = "AWS/ApplicationELB"
      metric_name = "HTTPCode_Target_5XX_Count"
      dimensions  = local.alb_dimensions
      period      = 60
      stat        = "Sum"
    }
  }
  metric_query {
    id = "e5xx"
    metric {
      namespace   = "AWS/ApplicationELB"
      metric_name = "HTTPCode_ELB_5XX_Count"
      dimensions  = { LoadBalancer = var.alb_arn_suffix }
      period      = 60
      stat        = "Sum"
    }
  }
}

resource "aws_cloudwatch_metric_alarm" "latency_p95" {
  alarm_name          = "${var.name_prefix}-latency-p95"
  alarm_description   = "p95 do tempo de resposta dos targets acima de ${var.p95_latency_threshold_seconds}s em 3 de 5 minutos. Causa mais comum: parceiro lento. Runbook: ${local.runbook.upstream}"
  namespace           = "AWS/ApplicationELB"
  metric_name         = "TargetResponseTime"
  dimensions          = local.alb_dimensions
  extended_statistic  = "p95"
  period              = 60
  evaluation_periods  = 5
  datapoints_to_alarm = 3
  comparison_operator = "GreaterThanThreshold"
  threshold           = var.p95_latency_threshold_seconds
  treat_missing_data  = "notBreaching"
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions
}

resource "aws_cloudwatch_metric_alarm" "upstream_unauthorized" {
  alarm_name          = "${var.name_prefix}-upstream-unauthorized"
  alarm_description   = "TOKEN EXPIRADO: o parceiro recusou o token mesmo depois da releitura do segredo. Ação: trocar o token (docs/token-rotation.md). Runbook: ${local.runbook.token}"
  namespace           = local.namespace
  metric_name         = "UpstreamUnauthorized"
  statistic           = "Sum"
  period              = 300
  evaluation_periods  = 1
  comparison_operator = "GreaterThanThreshold"
  threshold           = 0
  treat_missing_data  = "notBreaching"
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions
  depends_on          = [aws_cloudwatch_log_metric_filter.this]
}

resource "aws_cloudwatch_metric_alarm" "circuit_open" {
  alarm_name          = "${var.name_prefix}-circuit-open"
  alarm_description   = "Circuit breaker do parceiro aberto: o serviço está respondendo 503 sem chamar o parceiro. Runbook: ${local.runbook.upstream}"
  namespace           = local.namespace
  metric_name         = "CircuitOpen"
  statistic           = "Sum"
  period              = 60
  evaluation_periods  = 1
  comparison_operator = "GreaterThanThreshold"
  threshold           = 0
  treat_missing_data  = "notBreaching"
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions
  depends_on          = [aws_cloudwatch_log_metric_filter.this]
}

resource "aws_cloudwatch_metric_alarm" "secret_access" {
  alarm_name          = "${var.name_prefix}-secret-access-failure"
  alarm_description   = "A aplicação não conseguiu ler o token (AccessDenied, KMS ou segredo sem valor). Runbook: ${local.runbook.secret}"
  namespace           = local.namespace
  metric_name         = "SecretAccessFailures"
  statistic           = "Sum"
  period              = 300
  evaluation_periods  = 1
  comparison_operator = "GreaterThanThreshold"
  threshold           = 0
  treat_missing_data  = "notBreaching"
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions
  depends_on          = [aws_cloudwatch_log_metric_filter.this]
}

resource "aws_cloudwatch_metric_alarm" "tasks_below_desired" {
  alarm_name          = "${var.name_prefix}-tasks-below-desired"
  alarm_description   = "Menos tasks rodando que o desejado por 5 minutos seguidos (crash loop, OOM, falta de capacidade ou deploy travado). Runbook: ${local.runbook.crash} e ${local.runbook.deploy}"
  comparison_operator = "GreaterThanThreshold"
  threshold           = 0
  evaluation_periods  = 5
  datapoints_to_alarm = 5
  treat_missing_data  = "breaching"
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions

  metric_query {
    id          = "missing"
    expression  = "desired - running"
    label       = "Tasks faltando"
    return_data = true
  }
  metric_query {
    id = "desired"
    metric {
      namespace   = "ECS/ContainerInsights"
      metric_name = "DesiredTaskCount"
      dimensions  = local.ecs_dimensions
      period      = 60
      stat        = "Average"
    }
  }
  metric_query {
    id = "running"
    metric {
      namespace   = "ECS/ContainerInsights"
      metric_name = "RunningTaskCount"
      dimensions  = local.ecs_dimensions
      period      = 60
      stat        = "Average"
    }
  }
}

resource "aws_cloudwatch_metric_alarm" "unhealthy_hosts" {
  alarm_name          = "${var.name_prefix}-unhealthy-hosts"
  alarm_description   = "Targets não saudáveis no ALB por 3 minutos (health check /health falhando). Runbook: ${local.runbook.crash}"
  namespace           = "AWS/ApplicationELB"
  metric_name         = "UnHealthyHostCount"
  dimensions          = local.alb_dimensions
  statistic           = "Maximum"
  period              = 60
  evaluation_periods  = 3
  datapoints_to_alarm = 3
  comparison_operator = "GreaterThanThreshold"
  threshold           = 0
  treat_missing_data  = "notBreaching"
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions
}

# ---------- Burn rate do SLO (multi-janela, Google SRE Workbook) ----------
# Cada par de janelas vira um alarme composto "longa E curta": a longa garante que o gasto é
# relevante, a curta garante que ainda está acontecendo (reset rápido depois da correção).
locals {
  burn_windows = {
    fast-long  = { period = 3600, factor = 14.4 }
    fast-short = { period = 300, factor = 14.4 }
    slow-long  = { period = 21600, factor = 6 }
    slow-short = { period = 1800, factor = 6 }
  }
}

resource "aws_cloudwatch_metric_alarm" "burn" {
  for_each            = local.burn_windows
  alarm_name          = "${var.name_prefix}-slo-burn-${each.key}"
  alarm_description   = "Componente do alarme composto de burn rate: taxa de erro de /dispositivos acima de ${each.value.factor}x o error budget numa janela de ${each.value.period / 60} min."
  comparison_operator = "GreaterThanThreshold"
  threshold           = each.value.factor * local.error_budget * 100
  evaluation_periods  = 1
  treat_missing_data  = "notBreaching"

  metric_query {
    id          = "error_rate"
    expression  = "IF(requests >= ${var.burn_rate_min_requests}, 100 * errors / requests, 0)"
    label       = "Percentual de erro /dispositivos"
    return_data = true
  }
  metric_query {
    id = "requests"
    metric {
      namespace   = local.namespace
      metric_name = "DevicesRequests"
      period      = each.value.period
      stat        = "Sum"
    }
  }
  metric_query {
    id = "errors"
    metric {
      namespace   = local.namespace
      metric_name = "DevicesErrors"
      period      = each.value.period
      stat        = "Sum"
    }
  }

  depends_on = [aws_cloudwatch_log_metric_filter.this]
}

resource "aws_cloudwatch_composite_alarm" "burn_fast" {
  alarm_name        = "${var.name_prefix}-slo-burn-fast"
  alarm_description = "Burn rate 14,4x (1h e 5min): no ritmo atual o error budget de 30 dias acaba em ~2 dias. Página imediata. Runbook: ${local.runbook.upstream}"
  alarm_rule        = "ALARM(\"${aws_cloudwatch_metric_alarm.burn["fast-long"].alarm_name}\") AND ALARM(\"${aws_cloudwatch_metric_alarm.burn["fast-short"].alarm_name}\")"
  alarm_actions     = local.alarm_actions
  ok_actions        = local.alarm_actions
}

resource "aws_cloudwatch_composite_alarm" "burn_slow" {
  alarm_name        = "${var.name_prefix}-slo-burn-slow"
  alarm_description = "Burn rate 6x (6h e 30min): no ritmo atual o error budget de 30 dias acaba em ~5 dias. Ticket no mesmo dia. Runbook: ${local.runbook.upstream}"
  alarm_rule        = "ALARM(\"${aws_cloudwatch_metric_alarm.burn["slow-long"].alarm_name}\") AND ALARM(\"${aws_cloudwatch_metric_alarm.burn["slow-short"].alarm_name}\")"
  alarm_actions     = local.alarm_actions
  ok_actions        = local.alarm_actions
}
