# Dimensionamento do prod. Não aplicado neste case (só o dev é aplicado), mas validado no CI.
environment = "prod"
owner       = "gulinux86"

vpc_cidr          = "10.30.0.0/16"
nat_gateway_count = 2 # um NAT por AZ: a saída sobrevive à perda de uma AZ

task_cpu         = 512
task_memory      = 1024
cpu_architecture = "X86_64"
desired_count    = 2
min_capacity     = 2
max_capacity     = 6

log_retention_days          = 30
secret_recovery_window_days = 30
ecr_force_delete            = false
alb_deletion_protection     = true
enable_alb_access_logs      = true
container_insights          = true

# RT08
enable_waf      = true
require_api_key = true
