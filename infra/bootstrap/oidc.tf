# Provedor OIDC do GitHub. Só pode existir um por conta para esta URL.
resource "aws_iam_openid_connect_provider" "github" {
  count          = var.create_github_oidc_provider ? 1 : 0
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
  # A AWS valida o certificado do GitHub pela própria cadeia de CAs; o thumbprint é ignorado
  # para este provedor, mas o argumento continua aceito. Omitido de propósito.
}

data "aws_iam_openid_connect_provider" "github" {
  count = var.create_github_oidc_provider ? 0 : 1
  url   = "https://token.actions.githubusercontent.com"
}

locals {
  oidc_provider_arn = var.create_github_oidc_provider ? aws_iam_openid_connect_provider.github[0].arn : data.aws_iam_openid_connect_provider.github[0].arn
}

# ---------- Role de plan: pull requests e execuções manuais a partir da main ----------
data "aws_iam_policy_document" "plan_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    principals {
      type        = "Federated"
      identifiers = [local.oidc_provider_arn]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values = flatten([for p in local.repo_subject_prefixes : [
        "${p}:pull_request",
        "${p}:ref:refs/heads/main",
      ]])
    }
  }
}

resource "aws_iam_role" "plan" {
  name                 = "${var.project}-github-plan"
  description          = "GitHub Actions (pull requests e main): terraform plan somente leitura"
  assume_role_policy   = data.aws_iam_policy_document.plan_trust.json
  max_session_duration = 3600
}

resource "aws_iam_role_policy_attachment" "plan_readonly" {
  role       = aws_iam_role.plan.name
  policy_arn = "arn:${local.partition}:iam::aws:policy/ReadOnlyAccess"
}

data "aws_iam_policy_document" "plan_extra" {
  # Lock nativo do backend S3: o plan grava e apaga <key>.tflock. Só isso é gravável.
  statement {
    sid       = "StateLockFile"
    actions   = ["s3:PutObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.state.arn}/*.tflock"]
  }

  # ReadOnlyAccess também lê dados. Bloqueia explicitamente os que podem conter segredos.
  statement {
    sid    = "DenySecretValues"
    effect = "Deny"
    actions = [
      "secretsmanager:GetSecretValue",
      "secretsmanager:BatchGetSecretValue",
      "ssm:GetParameter",
      "ssm:GetParameters",
      "ssm:GetParametersByPath",
    ]
    resources = ["*"]
  }

  statement {
    sid           = "DenyObjectReadOutsideState"
    effect        = "Deny"
    actions       = ["s3:GetObject", "s3:GetObjectVersion"]
    not_resources = ["${aws_s3_bucket.state.arn}/*"]
  }
}

resource "aws_iam_role_policy" "plan_extra" {
  name   = "state-lock-and-deny-secrets"
  role   = aws_iam_role.plan.id
  policy = data.aws_iam_policy_document.plan_extra.json
}

# ---------- Role de deploy: só jobs que declaram o environment dev ou prod ----------
# O GitHub só emite o sub "environment:<nome>" para um job que declara o environment, e a
# política de branches do environment (só main) decide se esse job pode começar.
data "aws_iam_policy_document" "deploy_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    principals {
      type        = "Federated"
      identifiers = [local.oidc_provider_arn]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = flatten([for p in local.repo_subject_prefixes : [for e in var.deploy_environment_names : "${p}:environment:${e}"]])
    }
  }
}

resource "aws_iam_role" "deploy" {
  name                 = "${var.project}-github-deploy"
  description          = "GitHub Actions (environments dev e prod): build, push e terraform apply"
  assume_role_policy   = data.aws_iam_policy_document.deploy_trust.json
  max_session_duration = 3600
}

# Leitura para o refresh do Terraform: mesma base da role de plan, com os mesmos Deny.
resource "aws_iam_role_policy_attachment" "deploy_readonly" {
  role       = aws_iam_role.deploy.name
  policy_arn = "arn:${local.partition}:iam::aws:policy/ReadOnlyAccess"
}

resource "aws_iam_role_policy" "deploy_deny_secrets" {
  name   = "deny-secret-values"
  role   = aws_iam_role.deploy.id
  policy = data.aws_iam_policy_document.deploy_deny.json
}

data "aws_iam_policy_document" "deploy_deny" {
  statement {
    sid    = "DenySecretValues"
    effect = "Deny"
    actions = [
      "secretsmanager:GetSecretValue",
      "secretsmanager:BatchGetSecretValue",
      "secretsmanager:PutSecretValue",
    ]
    resources = ["*"]
  }
}

locals {
  deploy_policies = {
    compute = data.aws_iam_policy_document.deploy_compute.json
    support = data.aws_iam_policy_document.deploy_support.json
  }
}

resource "aws_iam_policy" "deploy" {
  for_each    = local.deploy_policies
  name        = "${var.project}-github-deploy-${each.key}"
  description = "Escrita limitada aos recursos do projeto ${var.project} (prefixo de nome e tags), parte ${each.key}"
  policy      = each.value
}

resource "aws_iam_role_policy_attachment" "deploy" {
  for_each   = aws_iam_policy.deploy
  role       = aws_iam_role.deploy.name
  policy_arn = each.value.arn
}
