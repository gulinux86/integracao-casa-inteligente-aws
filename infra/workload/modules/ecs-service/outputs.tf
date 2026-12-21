output "cluster_name" {
  description = "Nome do cluster ECS em que o service roda (repassado da camada foundation)."
  value       = var.cluster_name
}

output "service_name" {
  description = "Nome do service ECS."
  value       = aws_ecs_service.this.name
}

output "task_definition_arn" {
  description = "ARN da revisão da task definition aplicada."
  value       = aws_ecs_task_definition.this.arn
}

output "task_definition_family" {
  description = "Família da task definition."
  value       = aws_ecs_task_definition.this.family
}

output "log_group_name" {
  description = "Log group da aplicação (metric filters, Logs Insights)."
  value       = aws_cloudwatch_log_group.app.name
}

output "task_role_arn" {
  description = "Role da aplicação."
  value       = aws_iam_role.task.arn
}

output "task_security_group_id" {
  description = "Security group das tasks."
  value       = aws_security_group.task.id
}
