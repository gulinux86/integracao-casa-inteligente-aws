variable "name_prefix" {
  description = "Prefixo de nomes."
  type        = string
}

variable "alb_arn" {
  description = "ALB protegido."
  type        = string
}

variable "rate_limit_per_5min" {
  description = "Requisições por IP em 5 minutos antes de bloquear (regra baseada em taxa)."
  type        = number
  default     = 300
}

variable "log_retention_days" {
  description = "Retenção dos logs do WAF."
  type        = number
  default     = 14
}
