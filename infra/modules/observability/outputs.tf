output "sns_topic_arn" {
  description = "Tópico dos alarmes."
  value       = aws_sns_topic.alarms.arn
}

output "dashboard_name" {
  description = "Nome do dashboard de SLIs."
  value       = aws_cloudwatch_dashboard.this.dashboard_name
}

output "alarm_names" {
  description = "Alarmes que notificam (os componentes do burn rate ficam de fora)."
  value = [
    aws_cloudwatch_metric_alarm.alb_5xx_rate.alarm_name,
    aws_cloudwatch_metric_alarm.latency_p95.alarm_name,
    aws_cloudwatch_metric_alarm.upstream_unauthorized.alarm_name,
    aws_cloudwatch_metric_alarm.circuit_open.alarm_name,
    aws_cloudwatch_metric_alarm.secret_access.alarm_name,
    aws_cloudwatch_metric_alarm.tasks_below_desired.alarm_name,
    aws_cloudwatch_metric_alarm.unhealthy_hosts.alarm_name,
    aws_cloudwatch_composite_alarm.burn_fast.alarm_name,
    aws_cloudwatch_composite_alarm.burn_slow.alarm_name,
  ]
}

output "metric_namespace" {
  description = "Namespace das métricas dos logs."
  value       = local.namespace
}
