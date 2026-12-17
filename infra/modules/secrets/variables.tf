variable "name_prefix" {
  description = "Prefixo de nomes."
  type        = string
}

variable "use_customer_managed_kms" {
  description = "true cria uma CMK com rotação anual para o segredo (custo mensal por chave). false usa aws/secretsmanager."
  type        = bool
  default     = false
}

variable "create_api_key_secret" {
  description = "Cria o segredo da API key dos clientes (RT08)."
  type        = bool
  default     = true
}

variable "recovery_window_in_days" {
  description = "Janela de recuperação ao apagar o segredo: 0 (imediato) ou de 7 a 30 dias."
  type        = number
  default     = 30

  validation {
    condition     = var.recovery_window_in_days == 0 || (var.recovery_window_in_days >= 7 && var.recovery_window_in_days <= 30)
    error_message = "Use 0 ou um valor entre 7 e 30."
  }
}
