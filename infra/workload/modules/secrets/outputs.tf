output "secret_arn" {
  description = "ARN do segredo do token (sem valor)."
  value       = aws_secretsmanager_secret.partner_token.arn
}

output "api_key_secret_arn" {
  description = "ARN do segredo da API key (null se desabilitado). Sem valor."
  value       = var.create_api_key_secret ? aws_secretsmanager_secret.api_key[0].arn : null
}

output "kms_key_arn" {
  description = "ARN da CMK, ou null quando usa a chave gerenciada da AWS."
  value       = var.use_customer_managed_kms ? aws_kms_key.this[0].arn : null
}
