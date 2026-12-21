variable "name_prefix" {
  description = "Prefixo de nomes."
  type        = string
}

variable "log_group_name" {
  description = "Nome do log group da aplicação, ex.: /casa-inteligente/dev/service."
  type        = string
}

variable "log_retention_days" {
  description = "Retenção dos logs da aplicação."
  type        = number
  default     = 14
}

variable "vpc_id" {
  description = "VPC das tasks."
  type        = string
}

variable "private_subnet_ids" {
  description = "Subnets privadas (2 AZs ou mais)."
  type        = list(string)

  validation {
    condition     = length(var.private_subnet_ids) >= 2
    error_message = "Use pelo menos 2 subnets privadas (2 AZs)."
  }
}

variable "alb_security_group_id" {
  description = "Security group do ALB: única origem aceita pelas tasks."
  type        = string
}

variable "target_group_arn" {
  description = "Target group do ALB."
  type        = string
}

variable "alb_arn_suffix" {
  description = "Sufixo do ARN do ALB (autoscaling por requisições)."
  type        = string
}

variable "target_group_arn_suffix" {
  description = "Sufixo do ARN do target group (autoscaling por requisições)."
  type        = string
}

variable "container_image" {
  description = "Imagem com tag imutável ou digest, ex.: <repo>:<sha> ou <repo>@sha256:<digest>."
  type        = string

  validation {
    condition     = !endswith(var.container_image, ":latest")
    error_message = "Não use a tag latest: passe o SHA do git ou o digest."
  }
}

variable "ecr_repository_arn" {
  description = "Repositório de onde a execution role pode puxar imagens."
  type        = string
}

variable "container_port" {
  description = "Porta do contêiner."
  type        = number
  default     = 8080
}

variable "cpu" {
  description = "CPU da task em unidades (256 = 0,25 vCPU)."
  type        = number
  default     = 512
}

variable "memory" {
  description = "Memória da task em MiB."
  type        = number
  default     = 1024
}

variable "cpu_architecture" {
  description = "X86_64 ou ARM64 (Graviton, mais barato; exige imagem arm64)."
  type        = string
  default     = "X86_64"

  validation {
    condition     = contains(["X86_64", "ARM64"], var.cpu_architecture)
    error_message = "Use X86_64 ou ARM64."
  }
}

variable "desired_count" {
  description = "Tasks no primeiro deploy; depois o autoscaling decide."
  type        = number
  default     = 1
}

variable "min_capacity" {
  description = "Mínimo de tasks do autoscaling."
  type        = number
  default     = 1
}

variable "max_capacity" {
  description = "Máximo de tasks do autoscaling."
  type        = number
  default     = 2
}

variable "cpu_target_percent" {
  description = "Alvo de CPU média do target tracking."
  type        = number
  default     = 60
}

variable "requests_per_target" {
  description = "Alvo de ALBRequestCountPerTarget por minuto."
  type        = number
  default     = 600
}

variable "health_check_grace_period_seconds" {
  description = "Tempo que o ECS ignora o health check do ALB depois de iniciar a task (inicialização da JVM)."
  type        = number
  default     = 60
}

variable "stop_timeout_seconds" {
  description = "Tempo entre SIGTERM e SIGKILL (graceful shutdown)."
  type        = number
  default     = 30
}

variable "cluster_arn" {
  description = "ARN do cluster ECS (camada foundation)."
  type        = string
}

variable "cluster_name" {
  description = "Nome do cluster ECS (camada foundation), usado no alvo do autoscaling."
  type        = string
}

variable "wait_for_steady_state" {
  description = "terraform apply espera o rollout terminar (falha se o circuit breaker fizer rollback)."
  type        = bool
  default     = true
}

variable "secret_arn" {
  description = "ARN do segredo do token: único segredo que a task role pode ler."
  type        = string
}

variable "api_key_secret_arn" {
  description = "ARN do segredo da API key dos clientes (null desliga a exigência na aplicação)."
  type        = string
  default     = null
}

variable "kms_key_arn" {
  description = "CMK do segredo (null quando usa a chave gerenciada)."
  type        = string
  default     = null
}

variable "environment_variables" {
  description = "Variáveis de ambiente não sensíveis do contêiner."
  type        = map(string)
  default     = {}
}

variable "permissions_boundary_arn" {
  description = "Permissions boundary obrigatório das roles."
  type        = string
}
