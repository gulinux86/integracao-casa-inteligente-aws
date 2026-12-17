variable "name_prefix" {
  description = "Prefixo de nomes."
  type        = string
}

variable "keep_last_images" {
  description = "Quantidade de imagens com tag mantidas pela política de lifecycle."
  type        = number
  default     = 20
}

variable "force_delete" {
  description = "Permite apagar o repositório com imagens (true só em ambientes descartáveis)."
  type        = bool
  default     = false
}
