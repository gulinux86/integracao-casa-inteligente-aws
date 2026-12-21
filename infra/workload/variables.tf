variable "project" {
  description = "Nome do projeto (prefixo e tag project). Precisa bater com o bootstrap."
  type        = string
  default     = "casa-inteligente"
}

variable "environment" {
  description = "Nome do ambiente."
  type        = string
}

variable "owner" {
  description = "Responsável (tag owner)."
  type        = string
}

variable "state_bucket" {
  description = "Bucket de state (o mesmo do backend), para ler o state da camada foundation. Vem do secret TF_STATE_BUCKET no CI (TF_VAR_state_bucket)."
  type        = string
}

variable "region" {
  description = "Região AWS."
  type        = string
  default     = "us-east-1"
}

# ---------- ALB ----------
variable "certificate_arn" {
  description = "Certificado ACM para HTTPS. Vazio: só HTTP."
  type        = string
  default     = ""
}

variable "enable_alb_access_logs" {
  description = "Access logs do ALB no S3."
  type        = bool
  default     = false
}

variable "alb_deletion_protection" {
  description = "Proteção contra exclusão do ALB."
  type        = bool
  default     = false
}

# ---------- ECR / imagem ----------
variable "image_tag" {
  description = "Tag imutável da imagem (SHA completo do git), passada pelo pipeline com -var."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-f]{7,40}$", var.image_tag))
    error_message = "image_tag deve ser um SHA do git."
  }
}

variable "ecr_keep_last_images" {
  description = "Imagens mantidas no ECR."
  type        = number
  default     = 20
}

variable "ecr_force_delete" {
  description = "Permite destruir o repositório com imagens."
  type        = bool
  default     = false
}

# ---------- ECS ----------
variable "task_cpu" {
  description = "CPU da task (unidades)."
  type        = number
}

variable "task_memory" {
  description = "Memória da task (MiB)."
  type        = number
}

variable "cpu_architecture" {
  description = "X86_64 ou ARM64."
  type        = string
  default     = "X86_64"
}

variable "desired_count" {
  description = "Tasks no primeiro deploy."
  type        = number
}

variable "min_capacity" {
  description = "Mínimo de tasks."
  type        = number
}

variable "max_capacity" {
  description = "Máximo de tasks."
  type        = number
}

variable "log_retention_days" {
  description = "Retenção dos logs da aplicação e do WAF."
  type        = number
}

# ---------- Segredo ----------
variable "use_customer_managed_kms" {
  description = "CMK para o segredo (custo mensal)."
  type        = bool
  default     = false
}

variable "secret_recovery_window_days" {
  description = "Janela de recuperação do segredo ao destruir."
  type        = number
}

# ---------- Parceiro (não sensível; ver docs/open-questions.md) ----------
variable "upstream_url" {
  description = "Endpoint do parceiro."
  type        = string
  default     = "https://api-casainteligente.intelbras.com.br/produtos/listar-dispositivos/v1"
}

variable "upstream_method" {
  description = "Método HTTP do endpoint do parceiro (a documentação do parceiro usa POST com corpo JSON)."
  type        = string
  default     = "POST"
}

variable "upstream_auth_header" {
  description = "Cabeçalho de autenticação do parceiro."
  type        = string
  default     = "Authorization"
}

variable "upstream_auth_scheme" {
  description = "Esquema do cabeçalho (vazio envia só o token)."
  type        = string
  default     = "Bearer"
}

# ---------- Observabilidade ----------
variable "alarm_email" {
  description = "E-mail para os alarmes (confirmação manual da assinatura). Vazio: sem assinatura."
  type        = string
  default     = ""
}

variable "github_repository" {
  description = "dono/repositório no GitHub, usado nos links do runbook nas descrições dos alarmes."
  type        = string
  default     = "gulinux86/integracao-casa-inteligente-aws"
}

# ---------- Proteção do endpoint público (RT08) ----------
variable "enable_waf" {
  description = "AWS WAF no ALB (custo fixo mensal por Web ACL e regras, mais requisições)."
  type        = bool
  default     = false
}

variable "waf_rate_limit_per_5min" {
  description = "Limite de requisições por IP em 5 minutos no WAF."
  type        = number
  default     = 300
}

variable "require_api_key" {
  description = "Cria o segredo da API key e exige X-API-Key em /dispositivos."
  type        = bool
  default     = true
}
