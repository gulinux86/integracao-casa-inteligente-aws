variable "project" {
  description = "Nome do projeto (prefixo e tag project). Precisa bater com o bootstrap."
  type        = string
  default     = "casa-inteligente"
}

variable "environment" {
  description = "Nome do ambiente."
  type        = string

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment deve ser dev ou prod."
  }
}

variable "owner" {
  description = "Responsável (tag owner)."
  type        = string
}

variable "region" {
  description = "Região AWS."
  type        = string
  default     = "us-east-1"
}

# ---------- Rede ----------
variable "vpc_cidr" {
  description = "CIDR da VPC."
  type        = string
}

variable "nat_gateway_count" {
  description = "1 no dev (custo), um por AZ no prod (HA)."
  type        = number
}

variable "flow_logs_traffic_type" {
  description = "Tráfego registrado nos flow logs: ALL, ACCEPT ou REJECT."
  type        = string
  default     = "REJECT"
}

variable "flow_logs_retention_days" {
  description = "Retenção dos flow logs."
  type        = number
}

# ---------- ECS ----------
variable "container_insights" {
  description = "Container Insights no cluster."
  type        = bool
  default     = true
}
