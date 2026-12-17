variable "name_prefix" {
  description = "Prefixo de nomes, ex.: casa-inteligente-dev."
  type        = string
}

variable "log_group_prefix" {
  description = "Prefixo dos log groups, ex.: /casa-inteligente/dev."
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR da VPC (/16 recomendado)."
  type        = string
}

variable "az_count" {
  description = "Quantidade de zonas de disponibilidade (mínimo 2 para HA)."
  type        = number
  default     = 2

  validation {
    condition     = var.az_count >= 2 && var.az_count <= 3
    error_message = "Use 2 ou 3 AZs."
  }
}

variable "nat_gateway_count" {
  description = "NAT gateways: 1 (mais barato, ponto único de falha de saída) ou um por AZ (HA)."
  type        = number
  default     = 1

  validation {
    condition     = var.nat_gateway_count >= 1 && var.nat_gateway_count <= 3
    error_message = "Use de 1 a 3 NAT gateways."
  }
}

variable "flow_logs_retention_days" {
  description = "Retenção dos VPC flow logs no CloudWatch."
  type        = number
  default     = 14
}

variable "flow_logs_traffic_type" {
  description = "ALL, ACCEPT ou REJECT. REJECT reduz custo de ingestão mantendo o sinal de segurança."
  type        = string
  default     = "REJECT"
}

variable "permissions_boundary_arn" {
  description = "Permissions boundary obrigatório para roles IAM criadas (bootstrap)."
  type        = string
}
