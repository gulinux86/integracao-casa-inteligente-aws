output "secret_arn" {
  description = "ARN do segredo do token (sem valor)."
  value       = aws_secretsmanager_secret.partner_token.arn
}

output "kms_key_arn" {
  description = "ARN da CMK, ou null quando usa a chave gerenciada da AWS."
  value       = var.use_customer_managed_kms ? aws_kms_key.this[0].arn : null
}
