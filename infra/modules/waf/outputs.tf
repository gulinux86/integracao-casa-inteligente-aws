output "web_acl_arn" {
  description = "ARN da Web ACL."
  value       = aws_wafv2_web_acl.this.arn
}

output "web_acl_name" {
  description = "Nome da Web ACL (dimensão WebACL das métricas)."
  value       = aws_wafv2_web_acl.this.name
}
