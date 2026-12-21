resource "aws_ecs_cluster" "this" {
  # checkov:skip=CKV_AWS_65: controlado por container_insights (padrão true); o checkov não resolve a variável
  name = "${var.name_prefix}-cluster"

  setting {
    name  = "containerInsights"
    value = var.container_insights ? "enabled" : "disabled"
  }
}
