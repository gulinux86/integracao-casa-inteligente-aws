variable "name_prefix" {
  description = "Prefixo dos nomes (projeto-ambiente)."
  type        = string
}

variable "container_insights" {
  description = "Container Insights (métricas RunningTaskCount etc.; custo de métricas customizadas)."
  type        = bool
  default     = true
}
