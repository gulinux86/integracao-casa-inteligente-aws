data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

locals {
  account_id  = data.aws_caller_identity.current.account_id
  partition   = data.aws_partition.current.partition
  bucket_name = "${var.project}-tfstate-${local.account_id}-${var.region}"
  repo_full   = "${var.github_owner}/${var.github_repo}"

  # O GitHub emite o "sub" do OIDC em dois formatos: o clássico, repo:<dono>/<repo>, e o
  # imutável, repo:<dono>@<id do dono>/<repo>@<id do repo>, padrão em repositórios novos.
  # Aceitar os dois mantém as roles funcionando se o formato do repositório mudar.
  repo_subject_prefixes = compact([
    "repo:${local.repo_full}",
    var.github_owner_id != null && var.github_repo_id != null ? "repo:${var.github_owner}@${var.github_owner_id}/${var.github_repo}@${var.github_repo_id}" : "",
  ])

  tags = {
    project     = var.project
    environment = "shared"
    managed-by  = "terraform"
    owner       = var.owner
  }
}

# CMK opcional para o state. Padrão: chave gerenciada aws/s3 (sem custo de chave).
resource "aws_kms_key" "state" {
  count                   = var.use_customer_managed_kms ? 1 : 0
  description             = "${var.project} - criptografia do state do Terraform"
  enable_key_rotation     = true
  deletion_window_in_days = 30
  policy                  = data.aws_iam_policy_document.state_kms[0].json
}

data "aws_iam_policy_document" "state_kms" {
  count = var.use_customer_managed_kms ? 1 : 0

  # Política padrão de chave: delega o controle ao IAM da conta. O recurso "*" na política
  # de chave significa "esta chave" (exigência da AWS para key policies).
  statement {
    sid       = "EnableIAMUserPermissions"
    actions   = ["kms:*"]
    resources = ["*"]
    principals {
      type        = "AWS"
      identifiers = ["arn:${local.partition}:iam::${local.account_id}:root"]
    }
  }
}

resource "aws_kms_alias" "state" {
  count         = var.use_customer_managed_kms ? 1 : 0
  name          = "alias/${var.project}-tfstate"
  target_key_id = aws_kms_key.state[0].key_id
}

resource "aws_s3_bucket" "state" {
  # checkov:skip=CKV_AWS_144: replicação entre regiões dobra o custo e não é exigida no case (ver docs/checkov-findings.md)
  # checkov:skip=CKV2_AWS_62: notificações de eventos do bucket de state não agregam ao case
  # checkov:skip=CKV_AWS_18: access logs do bucket de state exigiriam outro bucket; CloudTrail cobre a auditoria de API

  bucket = local.bucket_name

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_s3_bucket_versioning" "state" {
  bucket = aws_s3_bucket.state.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  bucket = aws_s3_bucket.state.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = var.use_customer_managed_kms ? aws_kms_key.state[0].arn : null
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "state" {
  bucket                  = aws_s3_bucket.state.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "state" {
  bucket = aws_s3_bucket.state.id
  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "state" {
  bucket = aws_s3_bucket.state.id

  rule {
    id     = "expirar-versoes-antigas"
    status = "Enabled"
    filter {}

    noncurrent_version_expiration {
      noncurrent_days = var.noncurrent_version_retention_days
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }
}

data "aws_iam_policy_document" "state_bucket" {
  statement {
    sid       = "DenyInsecureTransport"
    effect    = "Deny"
    actions   = ["s3:*"]
    resources = [aws_s3_bucket.state.arn, "${aws_s3_bucket.state.arn}/*"]
    principals {
      type        = "*"
      identifiers = ["*"]
    }
    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "state" {
  bucket     = aws_s3_bucket.state.id
  policy     = data.aws_iam_policy_document.state_bucket.json
  depends_on = [aws_s3_bucket_public_access_block.state]
}
