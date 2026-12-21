# Contrato com a camada workload, que lê estas saídas por terraform_remote_state.
# Renomear ou apagar uma saída quebra o workload só na hora do plan; o script
# scripts/check-layer-contract.sh confere os nomes no CI antes disso.

output "environment" {
  description = "Ambiente deste state (o workload confere que bate com o dele)."
  value       = var.environment
}

output "vpc_id" {
  description = "VPC do ambiente."
  value       = module.network.vpc_id
}

output "vpc_cidr" {
  description = "CIDR da VPC."
  value       = module.network.vpc_cidr
}

output "public_subnet_ids" {
  description = "Sub-redes públicas (ALB)."
  value       = module.network.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Sub-redes privadas (tasks)."
  value       = module.network.private_subnet_ids
}

output "ecs_cluster_name" {
  description = "Nome do cluster ECS."
  value       = module.ecs_cluster.cluster_name
}

output "ecs_cluster_arn" {
  description = "ARN do cluster ECS."
  value       = module.ecs_cluster.cluster_arn
}
