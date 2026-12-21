# Base do prod: rede e cluster. Não aplicado neste case (só o dev é aplicado), mas validado no CI.
environment = "prod"
owner       = "gulinux86"

vpc_cidr          = "10.30.0.0/16"
nat_gateway_count = 2 # um NAT por AZ: a saída sobrevive à perda de uma AZ

flow_logs_retention_days = 30
container_insights       = true
