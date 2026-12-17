variable "name_prefix" {
  description = "Prefixo de nomes (máximo 28 caracteres por causa do limite de 32 do ALB)."
  type        = string

  validation {
    condition     = length(var.name_prefix) <= 28
    error_message = "name_prefix precisa ter no máximo 28 caracteres."
  }
}

variable "vpc_id" {
  description = "VPC do ALB."
  type        = string
}

variable "public_subnet_ids" {
  description = "Subnets públicas (uma por AZ)."
  type        = list(string)
}

variable "app_port" {
  description = "Porta do contêiner."
  type        = number
  default     = 8080
}

variable "health_check_path" {
  description = "Caminho do health check do target group."
  type        = string
  default     = "/health"
}

variable "deregistration_delay_seconds" {
  description = "Tempo para drenar conexões de um target antes de removê-lo. Menor que o stopTimeout da task."
  type        = number
  default     = 20
}

variable "allowed_ingress_cidrs" {
  description = "CIDRs que podem acessar o ALB."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "certificate_arn" {
  description = "Certificado ACM. Vazio: só HTTP (limitação documentada). Definido: HTTPS e redirecionamento de HTTP."
  type        = string
  default     = ""
}

variable "ssl_policy" {
  description = "Política TLS do listener HTTPS."
  type        = string
  default     = "ELBSecurityPolicy-TLS13-1-2-2021-06"
}

variable "enable_access_logs" {
  description = "Access logs do ALB em S3 (custo de armazenamento e requisições)."
  type        = bool
  default     = false
}

variable "access_logs_retention_days" {
  description = "Dias que os access logs ficam no S3."
  type        = number
  default     = 30
}

variable "deletion_protection" {
  description = "Proteção contra exclusão do ALB (true em prod)."
  type        = bool
  default     = false
}

variable "idle_timeout_seconds" {
  description = "Idle timeout do ALB."
  type        = number
  default     = 30
}
