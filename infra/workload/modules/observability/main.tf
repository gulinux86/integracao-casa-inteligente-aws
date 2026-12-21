data "aws_region" "current" {}

locals {
  region         = data.aws_region.current.region
  namespace      = "${var.metric_namespace}/${var.environment}"
  filters        = { for f in jsondecode(file("${path.module}/metric-filters.json")) : f.name => f }
  alarm_actions  = [aws_sns_topic.alarms.arn]
  error_budget   = (100 - var.slo_availability_target) / 100 # 0,005 para 99,5%
  alb_dimensions = { LoadBalancer = var.alb_arn_suffix, TargetGroup = var.target_group_arn_suffix }
  ecs_dimensions = { ClusterName = var.ecs_cluster_name, ServiceName = var.ecs_service_name }

  runbook = {
    token      = "${var.runbook_url}#1-token-do-parceiro-expirado-401"
    upstream   = "${var.runbook_url}#2-parceiro-com-5xx-ou-timeouts-e-circuit-breaker-aberto"
    deploy     = "${var.runbook_url}#3-deploy-falhou-e-voltou-por-rollback"
    crash      = "${var.runbook_url}#4-tasks-em-crash-loop-ou-encerradas-por-falta-de-memória"
    secret     = "${var.runbook_url}#5-accessdenied-ao-ler-o-segredo-ou-descriptografar-com-o-kms"
    alb_errors = "${var.runbook_url}#6-5xx-no-alb-sem-erros-do-parceiro"
  }
}

# ---------- Metric filters (definições em metric-filters.json, testadas por scripts/check_metric_filters.py) ----------
resource "aws_cloudwatch_log_metric_filter" "this" {
  for_each       = local.filters
  name           = "${var.name_prefix}-${each.key}"
  log_group_name = var.log_group_name
  pattern        = each.value.pattern

  metric_transformation {
    name          = each.key
    namespace     = local.namespace
    value         = each.value.value
    unit          = each.value.unit
    default_value = each.value.default_value
  }
}

# ---------- SNS ----------
resource "aws_sns_topic" "alarms" {
  # checkov:skip=CKV_AWS_26: o CloudWatch não publica em tópico cifrado com a chave gerenciada aws/sns; alarmes não carregam dados sensíveis
  name = "${var.name_prefix}-alarms"
}

data "aws_iam_policy_document" "alarms_topic" {
  statement {
    sid       = "AllowCloudWatchAlarms"
    actions   = ["sns:Publish"]
    resources = [aws_sns_topic.alarms.arn]
    principals {
      type        = "Service"
      identifiers = ["cloudwatch.amazonaws.com"]
    }
  }
}

resource "aws_sns_topic_policy" "alarms" {
  arn    = aws_sns_topic.alarms.arn
  policy = data.aws_iam_policy_document.alarms_topic.json
}

resource "aws_sns_topic_subscription" "email" {
  count     = var.alarm_email == "" ? 0 : 1
  topic_arn = aws_sns_topic.alarms.arn
  protocol  = "email"
  endpoint  = var.alarm_email
}
