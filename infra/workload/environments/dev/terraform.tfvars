# Aplicação do dev (a rede e o cluster estão em infra/foundation). Sem segredos: o token vai direto no Secrets Manager.
environment = "dev"
owner       = "gulinux86"

task_cpu         = 512
task_memory      = 1024
cpu_architecture = "X86_64"
desired_count    = 1
min_capacity     = 1
max_capacity     = 2

log_retention_days          = 14
secret_recovery_window_days = 0 # dev: apaga na hora para permitir recriar com o mesmo nome
ecr_force_delete            = true
alb_deletion_protection     = false
enable_alb_access_logs      = false

# RT08: WAF desligado no dev por custo; API key exigida nos dois ambientes.
enable_waf      = false
require_api_key = true
