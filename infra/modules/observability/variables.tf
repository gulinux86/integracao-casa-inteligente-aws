variable "name_prefix" {
  description = "Prefixo de nomes."
  type        = string
}

variable "environment" {
  description = "Ambiente (vai no namespace das métricas)."
  type        = string
}

variable "log_group_name" {
  description = "Log group da aplicação (JSON)."
  type        = string
}

variable "metric_namespace" {
  description = "Namespace das métricas criadas pelos metric filters."
  type        = string
  default     = "CasaInteligente"
}

variable "alarm_email" {
  description = "E-mail que recebe os alarmes (assinatura SNS precisa ser confirmada). Vazio: sem assinatura."
  type        = string
  default     = ""
}

variable "alb_arn_suffix" {
  description = "Dimensão LoadBalancer."
  type        = string
}

variable "target_group_arn_suffix" {
  description = "Dimensão TargetGroup."
  type        = string
}

variable "ecs_cluster_name" {
  description = "Cluster ECS."
  type        = string
}

variable "ecs_service_name" {
  description = "Service ECS."
  type        = string
}

variable "runbook_url" {
  description = "URL do docs/runbook.md no repositório (as descrições dos alarmes apontam para as seções)."
  type        = string
}

variable "error_rate_threshold_percent" {
  description = "Alarme de 5xx: percentual de respostas 5xx do ALB/target sobre o total."
  type        = number
  default     = 5
}

variable "p95_latency_threshold_seconds" {
  description = "Alarme de latência: p95 do TargetResponseTime."
  type        = number
  default     = 2
}

variable "slo_availability_target" {
  description = "SLO de disponibilidade de /dispositivos em 30 dias (percentual)."
  type        = number
  default     = 99.5
}

variable "burn_rate_min_requests" {
  description = "Mínimo de requisições na janela para avaliar burn rate (evita alarme com tráfego quase zero)."
  type        = number
  default     = 20
}
