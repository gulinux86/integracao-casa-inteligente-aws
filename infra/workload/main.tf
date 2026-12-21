# Camada workload: o que muda a cada deploy da aplicação. Lê a rede e o cluster da camada
# foundation pelo state dela (só leitura) e nunca altera esses recursos.
data "terraform_remote_state" "foundation" {
  backend = "s3"
  config = {
    bucket = var.state_bucket
    key    = "foundation/${var.environment}/terraform.tfstate"
    region = var.region
  }

  lifecycle {
    # Reprova o plan, com mensagem clara, se o foundation do ambiente ainda não foi
    # aplicado (state sem saídas) ou se o state lido é de outro ambiente.
    postcondition {
      condition     = try(self.outputs.environment, "") == var.environment
      error_message = "O state da camada foundation de ${var.environment} não existe ou é de outro ambiente. Aplique a camada foundation antes."
    }
  }
}

data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

locals {
  foundation = data.terraform_remote_state.foundation.outputs

  name_prefix      = "${var.project}-${var.environment}"
  log_group_prefix = "/${var.project}/${var.environment}"
  # Criado pelo bootstrap; toda role deste ambiente precisa dele (a role de deploy exige).
  permissions_boundary_arn = "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:policy/${var.project}-workload-boundary"
}

module "ecr" {
  source = "./modules/ecr"

  name_prefix      = local.name_prefix
  keep_last_images = var.ecr_keep_last_images
  force_delete     = var.ecr_force_delete
}

module "secrets" {
  source = "./modules/secrets"

  name_prefix              = local.name_prefix
  use_customer_managed_kms = var.use_customer_managed_kms
  recovery_window_in_days  = var.secret_recovery_window_days
  create_api_key_secret    = var.require_api_key
}

module "waf" {
  source = "./modules/waf"
  count  = var.enable_waf ? 1 : 0

  name_prefix         = local.name_prefix
  alb_arn             = module.alb.alb_arn
  rate_limit_per_5min = var.waf_rate_limit_per_5min
  log_retention_days  = var.log_retention_days
}

module "alb" {
  source = "./modules/alb"

  name_prefix         = local.name_prefix
  vpc_id              = local.foundation.vpc_id
  public_subnet_ids   = local.foundation.public_subnet_ids
  certificate_arn     = var.certificate_arn
  enable_access_logs  = var.enable_alb_access_logs
  deletion_protection = var.alb_deletion_protection
}

module "ecs_service" {
  source = "./modules/ecs-service"

  name_prefix             = local.name_prefix
  log_group_name          = "${local.log_group_prefix}/service"
  log_retention_days      = var.log_retention_days
  vpc_id                  = local.foundation.vpc_id
  private_subnet_ids      = local.foundation.private_subnet_ids
  alb_security_group_id   = module.alb.security_group_id
  target_group_arn        = module.alb.target_group_arn
  alb_arn_suffix          = module.alb.alb_arn_suffix
  target_group_arn_suffix = module.alb.target_group_arn_suffix
  cluster_arn             = local.foundation.ecs_cluster_arn
  cluster_name            = local.foundation.ecs_cluster_name

  container_image    = "${module.ecr.repository_url}:${var.image_tag}"
  ecr_repository_arn = module.ecr.repository_arn
  cpu                = var.task_cpu
  memory             = var.task_memory
  cpu_architecture   = var.cpu_architecture
  desired_count      = var.desired_count
  min_capacity       = var.min_capacity
  max_capacity       = var.max_capacity

  secret_arn               = module.secrets.secret_arn
  api_key_secret_arn       = module.secrets.api_key_secret_arn
  kms_key_arn              = module.secrets.kms_key_arn
  permissions_boundary_arn = local.permissions_boundary_arn

  environment_variables = {
    SPRING_PROFILES_ACTIVE = var.environment
    UPSTREAM_URL           = var.upstream_url
    UPSTREAM_METHOD        = var.upstream_method
    UPSTREAM_AUTH_HEADER   = var.upstream_auth_header
    UPSTREAM_AUTH_SCHEME   = var.upstream_auth_scheme
  }
}

module "observability" {
  source = "./modules/observability"

  name_prefix             = local.name_prefix
  environment             = var.environment
  log_group_name          = module.ecs_service.log_group_name
  alarm_email             = var.alarm_email
  alb_arn_suffix          = module.alb.alb_arn_suffix
  target_group_arn_suffix = module.alb.target_group_arn_suffix
  ecs_cluster_name        = module.ecs_service.cluster_name
  ecs_service_name        = module.ecs_service.service_name
  runbook_url             = "https://github.com/${var.github_repository}/blob/main/docs/runbook.md"
}
