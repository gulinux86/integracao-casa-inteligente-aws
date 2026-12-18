# Política de escrita da role de deploy. Regra: só recursos com prefixo "<project>-<env>"
# ou com a tag project=<project>. Curingas em Resource apenas onde a API da AWS não
# suporta permissão por recurso, cada um com comentário.
#
# Contra escalada de privilégio: toda role criada pelo deploy precisa carregar o
# permissions boundary "workload" (abaixo), então mesmo uma política inline ampla
# fica limitada ao que o serviço precisa.

locals {
  arn_prefix = {
    ec2   = "arn:${local.partition}:ec2:${var.region}:${local.account_id}"
    ecs   = "arn:${local.partition}:ecs:${var.region}:${local.account_id}"
    elb   = "arn:${local.partition}:elasticloadbalancing:${var.region}:${local.account_id}"
    logs  = "arn:${local.partition}:logs:${var.region}:${local.account_id}"
    cw    = "arn:${local.partition}:cloudwatch:${var.region}:${local.account_id}"
    sns   = "arn:${local.partition}:sns:${var.region}:${local.account_id}"
    sm    = "arn:${local.partition}:secretsmanager:${var.region}:${local.account_id}"
    kms   = "arn:${local.partition}:kms:${var.region}:${local.account_id}"
    ecr   = "arn:${local.partition}:ecr:${var.region}:${local.account_id}"
    waf   = "arn:${local.partition}:wafv2:${var.region}:${local.account_id}"
    iam   = "arn:${local.partition}:iam::${local.account_id}"
    s3    = "arn:${local.partition}:s3:::"
    xray  = "arn:${local.partition}:xray:${var.region}:${local.account_id}"
    cwdsh = "arn:${local.partition}:cloudwatch::${local.account_id}"
  }

  # Prefixos de nome dos ambientes: casa-inteligente-dev, casa-inteligente-prod.
  env_prefixes  = [for e in ["dev", "prod"] : "${var.project}-${e}"]
  boundary_name = "${var.project}-workload-boundary"
  boundary_arn  = "${local.arn_prefix.iam}:policy/${local.boundary_name}"
}

# A política fica em duas metades: uma só passaria do limite de 6.144 caracteres de uma
# managed policy da AWS. Metade 1: state, imagens, cômputo, balanceador e rede.
data "aws_iam_policy_document" "deploy_compute" {
  # ---- State remoto ----
  statement {
    sid       = "StateBucketList"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.state.arn]
  }
  statement {
    sid       = "StateObjects"
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.state.arn}/*"]
  }

  # ---- ECR ----
  statement {
    sid       = "EcrAuthToken"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"] # a AWS não suporta permissão por recurso nesta ação
  }
  statement {
    sid       = "EcrProjectRepos"
    actions   = ["ecr:*"]
    resources = [for p in local.env_prefixes : "${local.arn_prefix.ecr}:repository/${p}-*"]
  }

  # ---- ECS ----
  statement {
    sid     = "EcsProjectResources"
    actions = ["ecs:*"]
    resources = flatten([for p in local.env_prefixes : [
      "${local.arn_prefix.ecs}:cluster/${p}-*",
      "${local.arn_prefix.ecs}:service/${p}-*/*",
      "${local.arn_prefix.ecs}:task-definition/${p}-*:*",
      "${local.arn_prefix.ecs}:task/${p}-*/*",
    ]])
  }
  statement {
    sid = "EcsNoResourceLevel"
    # RegisterTaskDefinition e CreateCluster não aceitam ARN de recurso (limitação da AWS).
    # CreateCluster exige a tag do projeto na requisição.
    actions   = ["ecs:RegisterTaskDefinition", "ecs:CreateCluster"]
    resources = ["*"]
    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/project"
      values   = [var.project]
    }
  }
  statement {
    sid       = "EcsDeregisterUntagged"
    actions   = ["ecs:DeregisterTaskDefinition"]
    resources = ["*"] # sem suporte a recurso nem a tag na requisição (limitação da AWS)
  }

  # ---- ELB ----
  statement {
    sid     = "ElbProjectResources"
    actions = ["elasticloadbalancing:*"]
    resources = flatten([for p in local.env_prefixes : [
      "${local.arn_prefix.elb}:loadbalancer/app/${p}-*/*",
      "${local.arn_prefix.elb}:targetgroup/${p}-*/*",
      "${local.arn_prefix.elb}:listener/app/${p}-*/*",
      "${local.arn_prefix.elb}:listener-rule/app/${p}-*/*",
    ]])
  }

  # ---- EC2 / rede: criação exige a tag do projeto, alteração exige o recurso já marcado ----
  statement {
    sid = "Ec2CreateTagged"
    actions = [
      "ec2:CreateVpc", "ec2:CreateSubnet", "ec2:CreateRouteTable", "ec2:CreateInternetGateway",
      "ec2:CreateNatGateway", "ec2:AllocateAddress", "ec2:CreateSecurityGroup",
      "ec2:CreateVpcEndpoint", "ec2:CreateFlowLogs", "ec2:CreateNetworkAcl",
    ]
    resources = ["*"] # o ARN do recurso só existe depois de criado; o escopo vem da tag
    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/project"
      values   = [var.project]
    }
  }
  statement {
    sid       = "Ec2TagOnCreate"
    actions   = ["ec2:CreateTags"]
    resources = ["*"]
    condition {
      test     = "StringEquals"
      variable = "ec2:CreateAction"
      values = [
        "CreateVpc", "CreateSubnet", "CreateRouteTable", "CreateInternetGateway", "CreateNatGateway",
        "AllocateAddress", "CreateSecurityGroup", "CreateVpcEndpoint", "CreateFlowLogs", "CreateNetworkAcl",
        "AuthorizeSecurityGroupIngress", "AuthorizeSecurityGroupEgress",
      ]
    }
  }
  # Ao criar sub-rede, security group, route table, flow log, endpoint ou NAT, a AWS confere
  # a permissão também nos recursos "pai" (VPC, sub-rede, EIP, route table, SG). Neles a
  # condição aws:RequestTag não se aplica; o escopo vem da tag que o pai já tem.
  statement {
    sid = "Ec2CreateInTaggedParents"
    actions = [
      "ec2:CreateSubnet", "ec2:CreateRouteTable", "ec2:CreateSecurityGroup", "ec2:CreateVpcEndpoint",
      "ec2:CreateFlowLogs", "ec2:CreateNetworkAcl", "ec2:CreateNatGateway",
    ]
    resources = [for t in ["vpc", "subnet", "elastic-ip", "route-table", "security-group"] : "${local.arn_prefix.ec2}:${t}/*"]
    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/project"
      values   = [var.project]
    }
  }
  # Cada regra de security group é um recurso próprio (security-group-rule), criado com a
  # tag do projeto; o security group em si é conferido pela tag que já tem (Ec2ModifyTagged).
  statement {
    sid       = "Ec2CreateTaggedSgRules"
    actions   = ["ec2:AuthorizeSecurityGroupIngress", "ec2:AuthorizeSecurityGroupEgress"]
    resources = ["${local.arn_prefix.ec2}:security-group-rule/*"]
    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/project"
      values   = [var.project]
    }
  }
  # O security group default nasce com a VPC, criado pela AWS sem a tag do projeto; o
  # Terraform o adota e o marca. Só é permitido adicionar a tag project do próprio projeto.
  # Risco aceito: a role conseguiria marcar outro SG da conta; ela só é assumível pelos
  # environments dev e prod a partir da main.
  statement {
    sid       = "Ec2TagDefaultSecurityGroup"
    actions   = ["ec2:CreateTags"]
    resources = ["${local.arn_prefix.ec2}:security-group/*"]
    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/project"
      values   = [var.project]
    }
  }
  statement {
    sid = "Ec2ModifyTagged"
    actions = [
      "ec2:Delete*", "ec2:Modify*", "ec2:Associate*", "ec2:Disassociate*", "ec2:Attach*", "ec2:Detach*",
      "ec2:CreateRoute", "ec2:ReplaceRoute", "ec2:ReplaceRouteTableAssociation",
      "ec2:AuthorizeSecurityGroupIngress", "ec2:AuthorizeSecurityGroupEgress",
      "ec2:RevokeSecurityGroupIngress", "ec2:RevokeSecurityGroupEgress",
      "ec2:UpdateSecurityGroupRuleDescriptionsIngress", "ec2:UpdateSecurityGroupRuleDescriptionsEgress",
      "ec2:ReleaseAddress", "ec2:DisassociateAddress", "ec2:CreateTags", "ec2:DeleteTags",
    ]
    resources = ["*"] # escopo pela tag do recurso
    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/project"
      values   = [var.project]
    }
  }
  # O provider desassocia o EIP do NAT só pelo ID da associação, e a AWS autoriza a chamada
  # contra `*/*`, sem o recurso nem as tags dele: a condição por tag acima nunca casa e o
  # destroy falhava. Risco aceito: a role pode desassociar qualquer EIP da conta (não pode
  # liberar, criar nem associar fora do projeto).
  statement {
    sid       = "Ec2DisassociateAddressByAssociationId"
    actions   = ["ec2:DisassociateAddress"]
    resources = ["*"]
  }

}

# Metade 2: IAM, observabilidade, segredos, chaves, auto scaling, logs do ALB e WAF.
data "aws_iam_policy_document" "deploy_support" {
  # ---- IAM: roles dos ambientes, sempre com o permissions boundary ----
  statement {
    sid       = "IamCreateRoleWithBoundary"
    actions   = ["iam:CreateRole", "iam:PutRolePolicy", "iam:PutRolePermissionsBoundary"]
    resources = [for p in local.env_prefixes : "${local.arn_prefix.iam}:role/${p}-*"]
    condition {
      test     = "StringEquals"
      variable = "iam:PermissionsBoundary"
      values   = [local.boundary_arn]
    }
  }
  statement {
    sid = "IamManageEnvRoles"
    actions = [
      "iam:DeleteRole", "iam:DeleteRolePolicy", "iam:TagRole", "iam:UntagRole",
      "iam:UpdateRole", "iam:UpdateRoleDescription", "iam:UpdateAssumeRolePolicy",
    ]
    resources = [for p in local.env_prefixes : "${local.arn_prefix.iam}:role/${p}-*"]
  }
  statement {
    sid       = "IamPassEnvRoles"
    actions   = ["iam:PassRole"]
    resources = [for p in local.env_prefixes : "${local.arn_prefix.iam}:role/${p}-*"]
    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["ecs-tasks.amazonaws.com", "vpc-flow-logs.amazonaws.com"]
    }
  }
  statement {
    sid       = "IamServiceLinkedRoles"
    actions   = ["iam:CreateServiceLinkedRole"]
    resources = ["${local.arn_prefix.iam}:role/aws-service-role/*"]
    condition {
      test     = "StringEquals"
      variable = "iam:AWSServiceName"
      values = [
        "ecs.amazonaws.com", "elasticloadbalancing.amazonaws.com",
        "ecs.application-autoscaling.amazonaws.com",
      ]
    }
  }

  # ---- Logs, métricas, alarmes, dashboard, SNS ----
  statement {
    sid     = "LogsProjectGroups"
    actions = ["logs:*"]
    resources = [
      "${local.arn_prefix.logs}:log-group:/${var.project}/*",
      "${local.arn_prefix.logs}:log-group:aws-waf-logs-${var.project}-*",
    ]
  }
  statement {
    sid       = "CloudWatchAlarms"
    actions   = ["cloudwatch:PutMetricAlarm", "cloudwatch:DeleteAlarms", "cloudwatch:TagResource", "cloudwatch:UntagResource"]
    resources = [for p in local.env_prefixes : "${local.arn_prefix.cw}:alarm:${p}-*"]
  }
  statement {
    sid = "CloudWatchCompositeAlarms"
    # PutCompositeAlarm é autorizado primeiro contra alarm:* e depois contra o ARN do alarme
    # (ambos vistos no CloudTrail), e a chamada não traz as tags na forma que aws:RequestTag
    # avalia. Risco aceito: a role pode criar ou sobrescrever alarmes compostos da conta, que
    # não dão acesso a dados nem a outros recursos.
    actions   = ["cloudwatch:PutCompositeAlarm"]
    resources = ["${local.arn_prefix.cw}:alarm:*"]
  }

  statement {
    sid       = "CloudWatchDashboards"
    actions   = ["cloudwatch:PutDashboard", "cloudwatch:DeleteDashboards"]
    resources = [for p in local.env_prefixes : "${local.arn_prefix.cwdsh}:dashboard/${p}-*"]
  }
  statement {
    sid       = "SnsProjectTopics"
    actions   = ["sns:*"]
    resources = [for p in local.env_prefixes : "${local.arn_prefix.sns}:${p}-*"]
  }

  # ---- Secrets Manager (sem ler nem gravar o valor: ver deny-secret-values) ----
  statement {
    sid = "SecretsProjectMetadata"
    actions = [
      "secretsmanager:CreateSecret", "secretsmanager:DeleteSecret", "secretsmanager:UpdateSecret",
      "secretsmanager:DescribeSecret", "secretsmanager:TagResource", "secretsmanager:UntagResource",
      "secretsmanager:PutResourcePolicy", "secretsmanager:DeleteResourcePolicy",
      "secretsmanager:RestoreSecret", "secretsmanager:GetResourcePolicy",
    ]
    resources = [for p in local.env_prefixes : "${local.arn_prefix.sm}:secret:${p}-*"]
  }

  # ---- KMS (só quando use_customer_managed_kms = true nos ambientes) ----
  statement {
    sid       = "KmsCreateTagged"
    actions   = ["kms:CreateKey", "kms:TagResource"]
    resources = ["*"] # CreateKey não tem ARN antes de existir; escopo pela tag
    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/project"
      values   = [var.project]
    }
  }
  statement {
    sid = "KmsManageTagged"
    actions = [
      "kms:EnableKeyRotation", "kms:PutKeyPolicy", "kms:ScheduleKeyDeletion", "kms:UpdateKeyDescription",
      "kms:CreateAlias", "kms:DeleteAlias", "kms:UntagResource", "kms:CreateGrant",
    ]
    resources = ["${local.arn_prefix.kms}:key/*"]
    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/project"
      values   = [var.project]
    }
  }
  statement {
    sid       = "KmsProjectAliases"
    actions   = ["kms:CreateAlias", "kms:DeleteAlias"]
    resources = [for p in local.env_prefixes : "${local.arn_prefix.kms}:alias/${p}-*"]
  }

  # ---- Application Auto Scaling ----
  statement {
    sid = "AppAutoScaling"
    actions = [
      "application-autoscaling:RegisterScalableTarget", "application-autoscaling:DeregisterScalableTarget",
      "application-autoscaling:PutScalingPolicy", "application-autoscaling:DeleteScalingPolicy",
      "application-autoscaling:PutScheduledAction", "application-autoscaling:DeleteScheduledAction",
      "application-autoscaling:TagResource", "application-autoscaling:UntagResource",
    ]
    resources = ["*"] # o ARN do scalable target é gerado pela AWS e não tem o prefixo do projeto
  }

  # ---- S3 dos access logs do ALB ----
  statement {
    sid = "AlbLogBuckets"
    actions = [
      "s3:CreateBucket", "s3:DeleteBucket", "s3:ListBucket", "s3:ListBucketVersions",
      "s3:PutBucketPolicy", "s3:DeleteBucketPolicy", "s3:PutBucketPublicAccessBlock",
      "s3:PutEncryptionConfiguration", "s3:PutLifecycleConfiguration", "s3:PutBucketTagging",
      "s3:PutBucketOwnershipControls", "s3:DeleteObject", "s3:DeleteObjectVersion",
    ]
    resources = flatten([for p in local.env_prefixes : ["${local.arn_prefix.s3}${p}-*", "${local.arn_prefix.s3}${p}-*/*"]])
  }

  # ---- WAF (RT08) ----
  statement {
    sid     = "WafProjectResources"
    actions = ["wafv2:*"]
    resources = concat(
      [for p in local.env_prefixes : "${local.arn_prefix.waf}:regional/webacl/${p}-*/*"],
      [for p in local.env_prefixes : "${local.arn_prefix.waf}:regional/ipset/${p}-*/*"],
      ["${local.arn_prefix.waf}:regional/managedruleset/*/*"],
    )
  }
  statement {
    sid = "WafLogDelivery"
    # Entrega de logs do WAF para o CloudWatch Logs: a AWS exige Resource "*" nessas ações.
    actions = [
      "logs:CreateLogDelivery", "logs:DeleteLogDelivery", "logs:GetLogDelivery", "logs:ListLogDeliveries",
      "logs:PutResourcePolicy", "logs:DescribeResourcePolicies",
    ]
    resources = ["*"]
  }
  statement {
    sid       = "WafAssociateProjectAlb"
    actions   = ["wafv2:AssociateWebACL", "wafv2:DisassociateWebACL", "elasticloadbalancing:SetWebAcl"]
    resources = [for p in local.env_prefixes : "${local.arn_prefix.elb}:loadbalancer/app/${p}-*/*"]
  }
}

# Teto de permissões de qualquer role criada pelos ambientes.
data "aws_iam_policy_document" "workload_boundary" {
  statement {
    sid       = "Logs"
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents", "logs:DescribeLogStreams"]
    resources = ["${local.arn_prefix.logs}:log-group:/${var.project}/*"]
  }
  statement {
    sid       = "FlowLogsDescribe"
    actions   = ["logs:DescribeLogGroups"]
    resources = ["*"] # Describe sem suporte a recurso
  }
  statement {
    sid       = "EcrAuth"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"] # sem suporte a recurso
  }
  statement {
    sid       = "EcrPull"
    actions   = ["ecr:BatchGetImage", "ecr:GetDownloadUrlForLayer", "ecr:BatchCheckLayerAvailability"]
    resources = [for p in local.env_prefixes : "${local.arn_prefix.ecr}:repository/${p}-*"]
  }
  statement {
    sid       = "ReadProjectSecrets"
    actions   = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
    resources = [for p in local.env_prefixes : "${local.arn_prefix.sm}:secret:${p}-*"]
  }
  statement {
    sid       = "DecryptViaSecretsManager"
    actions   = ["kms:Decrypt"]
    resources = ["${local.arn_prefix.kms}:key/*"]
    condition {
      test     = "StringEquals"
      variable = "kms:ViaService"
      values   = ["secretsmanager.${var.region}.amazonaws.com"]
    }
  }
  statement {
    sid       = "Tracing"
    actions   = ["xray:PutTraceSegments", "xray:PutTelemetryRecords", "xray:GetSamplingRules", "xray:GetSamplingTargets"]
    resources = ["*"] # X-Ray não suporta permissão por recurso nessas ações
  }
}

resource "aws_iam_policy" "workload_boundary" {
  name        = local.boundary_name
  description = "Permissions boundary obrigatório para roles criadas pelos ambientes de ${var.project}"
  policy      = data.aws_iam_policy_document.workload_boundary.json
}
