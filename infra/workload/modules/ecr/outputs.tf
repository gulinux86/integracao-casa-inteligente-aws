output "repository_url" {
  description = "URL do repositório para docker push."
  value       = aws_ecr_repository.this.repository_url
}

output "repository_arn" {
  description = "ARN do repositório (política de pull da execution role)."
  value       = aws_ecr_repository.this.arn
}

output "repository_name" {
  description = "Nome do repositório."
  value       = aws_ecr_repository.this.name
}
