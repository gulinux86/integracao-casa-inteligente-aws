output "alb_arn" {
  description = "ARN do ALB."
  value       = aws_lb.this.arn
}

output "alb_arn_suffix" {
  description = "Sufixo do ARN (dimensão LoadBalancer das métricas do CloudWatch)."
  value       = aws_lb.this.arn_suffix
}

output "alb_dns_name" {
  description = "DNS público do ALB."
  value       = aws_lb.this.dns_name
}

output "security_group_id" {
  description = "Security group do ALB."
  value       = aws_security_group.alb.id
}

output "target_group_arn" {
  description = "ARN do target group."
  value       = aws_lb_target_group.this.arn
}

output "target_group_arn_suffix" {
  description = "Sufixo do ARN do target group (dimensão TargetGroup das métricas)."
  value       = aws_lb_target_group.this.arn_suffix
}

output "base_url" {
  description = "URL base do serviço (http ou https conforme o certificado)."
  value       = "${local.https ? "https" : "http"}://${aws_lb.this.dns_name}"
}
