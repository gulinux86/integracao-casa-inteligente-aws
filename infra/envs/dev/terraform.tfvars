# Dimensionamento do dev. Sem segredos (o token vai direto no Secrets Manager).
environment = "dev"
owner       = "gulinux86"

vpc_cidr          = "10.20.0.0/16"
nat_gateway_count = 1 # custo: um NAT só; a saída para a internet fica em uma AZ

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
container_insights          = true

# RT08: WAF desligado no dev por custo; API key exigida nos dois ambientes.
enable_waf      = false
require_api_key = true
