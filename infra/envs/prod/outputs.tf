output "service_url" {
  description = "URL pública do serviço."
  value       = module.alb.base_url
}

output "ecr_repository_url" {
  description = "Repositório da imagem."
  value       = module.ecr.repository_url
}

output "partner_token_secret_arn" {
  description = "ARN do segredo do token (use em put-secret-value). Sem valor."
  value       = module.secrets.secret_arn
}

output "ecs_cluster_name" {
  description = "Cluster ECS."
  value       = module.ecs_service.cluster_name
}

output "ecs_service_name" {
  description = "Service ECS."
  value       = module.ecs_service.service_name
}

output "task_definition_arn" {
  description = "Revisão da task definition aplicada (o smoke test confere que é a que está rodando)."
  value       = module.ecs_service.task_definition_arn
}

output "app_log_group_name" {
  description = "Log group da aplicação."
  value       = module.ecs_service.log_group_name
}
