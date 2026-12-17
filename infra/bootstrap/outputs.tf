output "state_bucket_name" {
  description = "Bucket do state remoto. Vai no backend.hcl de cada ambiente."
  value       = aws_s3_bucket.state.bucket
}

output "region" {
  description = "Região do bucket de state."
  value       = var.region
}

output "plan_role_arn" {
  description = "Role OIDC somente leitura para pull requests e plans manuais (secret AWS_PLAN_ROLE_ARN do GitHub)."
  value       = aws_iam_role.plan.arn
}

output "deploy_role_arn" {
  description = "Role OIDC de deploy dos environments dev e prod (secret AWS_DEPLOY_ROLE_ARN do GitHub)."
  value       = aws_iam_role.deploy.arn
}

output "oidc_provider_arn" {
  description = "ARN do provedor OIDC do GitHub usado pelas roles."
  value       = local.oidc_provider_arn
}

output "workload_permissions_boundary_arn" {
  description = "Permissions boundary obrigatório das roles criadas pelos ambientes."
  value       = aws_iam_policy.workload_boundary.arn
}
