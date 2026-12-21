# Base do dev: rede e cluster. Sem segredos.
environment = "dev"
owner       = "gulinux86"

vpc_cidr          = "10.20.0.0/16"
nat_gateway_count = 1 # custo: um NAT só; a saída para a internet fica em uma AZ

flow_logs_retention_days = 14
container_insights       = true
