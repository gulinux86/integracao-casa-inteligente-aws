# Camada foundation: a base de cada ambiente, que muda pouco e da qual o workload depende.
# Rede (VPC, sub-redes, NAT, flow logs) e o cluster ECS. O workload lê as saídas deste
# state por terraform_remote_state (outputs.tf é o contrato entre as camadas).
data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

locals {
  name_prefix      = "${var.project}-${var.environment}"
  log_group_prefix = "/${var.project}/${var.environment}"
  # Criado pelo bootstrap; toda role deste ambiente precisa dele (a role de deploy exige).
  permissions_boundary_arn = "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:policy/${var.project}-workload-boundary"
}

module "network" {
  source = "./modules/network"

  name_prefix              = local.name_prefix
  log_group_prefix         = local.log_group_prefix
  vpc_cidr                 = var.vpc_cidr
  az_count                 = 2
  nat_gateway_count        = var.nat_gateway_count
  flow_logs_retention_days = var.flow_logs_retention_days
  flow_logs_traffic_type   = var.flow_logs_traffic_type
  permissions_boundary_arn = local.permissions_boundary_arn
}

module "ecs_cluster" {
  source = "./modules/ecs-cluster"

  name_prefix        = local.name_prefix
  container_insights = var.container_insights
}
