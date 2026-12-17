variable "project" {
  description = "Nome do projeto. Prefixo de todos os recursos e valor da tag project."
  type        = string
  default     = "casa-inteligente"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,20}$", var.project))
    error_message = "Use 3 a 21 caracteres: minúsculas, números e hífen."
  }
}

variable "owner" {
  description = "Responsável pelos recursos (tag owner)."
  type        = string
}

variable "region" {
  description = "Região AWS padrão do projeto."
  type        = string
  default     = "us-east-1"
}

variable "github_owner" {
  description = "Dono (usuário ou organização) do repositório no GitHub."
  type        = string
}

variable "github_repo" {
  description = "Nome do repositório no GitHub."
  type        = string
  default     = "integracao-casa-inteligente-aws"
}

variable "github_owner_id" {
  description = "ID numérico do dono no GitHub, para o formato imutável do sub do OIDC (gh api repos/<dono>/<repo> --jq .owner.id). Público, não é segredo."
  type        = number
  default     = null
}

variable "github_repo_id" {
  description = "ID numérico do repositório no GitHub, para o formato imutável do sub do OIDC (gh api repos/<dono>/<repo> --jq .id). Público, não é segredo."
  type        = number
  default     = null
}

variable "create_github_oidc_provider" {
  description = "Cria o provedor OIDC do GitHub. Use false se a conta já tiver um (só pode existir um por URL)."
  type        = bool
  default     = true
}

variable "use_customer_managed_kms" {
  description = "true cria uma CMK com rotação para o bucket de state (custo mensal por chave). false usa a chave gerenciada aws/s3."
  type        = bool
  default     = false
}

variable "noncurrent_version_retention_days" {
  description = "Dias que versões antigas do state ficam guardadas antes de expirar."
  type        = number
  default     = 90
}

variable "deploy_environment_names" {
  description = "Environments do GitHub cujos jobs podem assumir a role de deploy."
  type        = list(string)
  default     = ["dev", "prod"]
}
