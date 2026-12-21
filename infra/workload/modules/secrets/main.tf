data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

resource "aws_kms_key" "this" {
  count                   = var.use_customer_managed_kms ? 1 : 0
  description             = "${var.name_prefix} - token do parceiro no Secrets Manager"
  enable_key_rotation     = true
  deletion_window_in_days = 30
  policy                  = data.aws_iam_policy_document.kms[0].json
}

data "aws_iam_policy_document" "kms" {
  count = var.use_customer_managed_kms ? 1 : 0

  # Política padrão de chave: delega ao IAM da conta. "*" em key policy significa "esta chave".
  statement {
    sid       = "EnableIAMUserPermissions"
    actions   = ["kms:*"]
    resources = ["*"]
    principals {
      type        = "AWS"
      identifiers = ["arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:root"]
    }
  }
}

resource "aws_kms_alias" "this" {
  count         = var.use_customer_managed_kms ? 1 : 0
  name          = "alias/${var.name_prefix}-partner-token"
  target_key_id = aws_kms_key.this[0].key_id
}

# Só o "contêiner" do segredo. NÃO existe aws_secretsmanager_secret_version neste projeto:
# o valor é gravado à mão (docs/token-rotation.md) e nunca passa pelo state nem pelo plan.
resource "aws_secretsmanager_secret" "partner_token" {
  # checkov:skip=CKV2_AWS_57: o token é emitido manualmente no portal do parceiro; não há API para rotação automática
  # checkov:skip=CKV_AWS_149: CMK opcional (use_customer_managed_kms); padrão aws/secretsmanager, aceito pelo case
  name                    = "${var.name_prefix}-partner-token"
  description             = "Token de acesso a API do parceiro Casa Inteligente. Valor cadastrado manualmente."
  kms_key_id              = var.use_customer_managed_kms ? aws_kms_key.this[0].arn : null
  recovery_window_in_days = var.recovery_window_in_days
}

# Chave que os clientes enviam em X-API-Key (RT08). Também sem versão: valor cadastrado à mão.
resource "aws_secretsmanager_secret" "api_key" {
  # checkov:skip=CKV2_AWS_57: rotação da API key exige coordenar com os clientes; processo manual em docs/token-rotation.md
  # checkov:skip=CKV_AWS_149: CMK opcional (use_customer_managed_kms); padrão aws/secretsmanager
  count                   = var.create_api_key_secret ? 1 : 0
  name                    = "${var.name_prefix}-api-key"
  description             = "API key exigida dos clientes em /dispositivos. Valor cadastrado manualmente."
  kms_key_id              = var.use_customer_managed_kms ? aws_kms_key.this[0].arn : null
  recovery_window_in_days = var.recovery_window_in_days
}
