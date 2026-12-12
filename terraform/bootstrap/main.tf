# Bootstrap (una sola vez).
#
# Crea el state remoto, el OIDC de GitHub, el rol de deploy y el budget.
# Se aplica con credenciales de administrador; el workflow no lo ejecuta.
# El state de este directorio es local y no se commitea.

data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

# ---------------------------------------------------------------------------
# State remoto
# ---------------------------------------------------------------------------

# State remoto: versionado, cifrado y privado. `force_destroy = false`
# a propósito: destruir este bucket pierde la referencia al state.
resource "aws_s3_bucket" "state" {
  bucket_prefix = "${var.project}-tfstate"
  force_destroy = false
}

resource "aws_s3_bucket_public_access_block" "state" {
  bucket = aws_s3_bucket.state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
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
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "state" {
  bucket = aws_s3_bucket.state.id

  rule {
    id     = "expire-noncurrent-versions"
    status = "Enabled"

    filter {}

    noncurrent_version_expiration {
      noncurrent_days = 90
    }
  }
}

# ---------------------------------------------------------------------------
# OIDC de GitHub
# ---------------------------------------------------------------------------

# Proveedor OIDC de GitHub. Los thumbprints corresponden a la cadena actual
# de `token.actions.githubusercontent.com`; si STS empieza a rechazar el token,
# hay que verificar/actualizar esta lista.
resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]

  thumbprint_list = [
    "cabd2a79a1076a31f21d253635cb039d4329a5e8",
    "ab9d0263244dd0326eb67015705a667e79cfe998",
    "cbcfd09ce3cd22d99d94e58f92e9898fbee51a5e",
  ]
}

# Trust restringido al repositorio.
#
# `github_subject_prefix` es el "immutable subject" de GitHub: incluye los IDs
# de owner y repo, no solo el nombre. `environment:production` cubre el job que
# usa environment; `ref:refs/heads/main` cubre un job que no lo usa.
data "aws_iam_policy_document" "github_assume" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values = [
        "${var.github_subject_prefix}:ref:refs/heads/main",
        "${var.github_subject_prefix}:environment:production",
      ]
    }
  }
}

resource "aws_iam_role" "deploy" {
  name               = "${var.project}-github-deploy"
  assume_role_policy = data.aws_iam_policy_document.github_assume.json
}

# ---------------------------------------------------------------------------
# Permisos del rol de deploy
# ---------------------------------------------------------------------------

data "aws_iam_policy_document" "deploy" {
  # State remoto: leer, escribir y borrar el lock. No puede borrar el bucket.
  statement {
    sid = "TerraformState"

    actions = [
      "s3:ListBucket",
      "s3:GetBucketLocation",
      "s3:GetBucketVersioning",
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject",
    ]

    resources = [
      aws_s3_bucket.state.arn,
      "${aws_s3_bucket.state.arn}/*",
    ]
  }

  # Bucket del sitio: Terraform lo crea, configura y lo destruye.
  statement {
    sid       = "SiteBucket"
    actions   = ["s3:*"]
    resources = ["arn:${data.aws_partition.current.partition}:s3:::${var.project}-site*"]
  }

  statement {
    sid       = "SiteObjects"
    actions   = ["s3:*"]
    resources = ["arn:${data.aws_partition.current.partition}:s3:::${var.project}-site*/*"]
  }

  # CloudFront es global y no permite acotar todas las acciones por ARN.
  # Incluye distribución, OAC, cache policies e invalidaciones del deploy.
  statement {
    sid = "CloudFront"

    actions = [
      "cloudfront:CreateDistribution",
      "cloudfront:CreateDistributionWithTags",
      "cloudfront:GetDistribution",
      "cloudfront:GetDistributionConfig",
      "cloudfront:UpdateDistribution",
      "cloudfront:DeleteDistribution",
      "cloudfront:ListDistributions",
      "cloudfront:CreateOriginAccessControl",
      "cloudfront:GetOriginAccessControl",
      "cloudfront:GetOriginAccessControlConfig",
      "cloudfront:UpdateOriginAccessControl",
      "cloudfront:DeleteOriginAccessControl",
      "cloudfront:ListOriginAccessControls",
      "cloudfront:CreateCachePolicy",
      "cloudfront:GetCachePolicy",
      "cloudfront:GetCachePolicyConfig",
      "cloudfront:UpdateCachePolicy",
      "cloudfront:DeleteCachePolicy",
      "cloudfront:ListCachePolicies",
      "cloudfront:CreateInvalidation",
      "cloudfront:GetInvalidation",
      "cloudfront:ListInvalidations",
      "cloudfront:TagResource",
      "cloudfront:UntagResource",
      "cloudfront:ListTagsForResource",
    ]

    resources = ["*"]
  }

  # Ciclo de vida de la Lambda. Incluye las lecturas que el provider hace
  # durante refresh: code signing config y concurrencia reservada.
  statement {
    sid = "Lambda"

    actions = [
      "lambda:CreateFunction",
      "lambda:DeleteFunction",
      "lambda:GetFunction",
      "lambda:GetFunctionConfiguration",
      "lambda:GetFunctionCodeSigningConfig",
      "lambda:GetFunctionConcurrency",
      "lambda:UpdateFunctionCode",
      "lambda:UpdateFunctionConfiguration",
      "lambda:AddPermission",
      "lambda:RemovePermission",
      "lambda:GetPolicy",
      "lambda:ListTags",
      "lambda:TagResource",
      "lambda:UntagResource",
      "lambda:ListVersionsByFunction",
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:lambda:${var.region}:${data.aws_caller_identity.current.account_id}:function:${var.project}-*",
      "arn:${data.aws_partition.current.partition}:lambda:${var.region}:${data.aws_caller_identity.current.account_id}:function:${var.project}-*:*",
    ]
  }

  # API Gateway HTTP API: acciones genéricas del plano de control más tags
  # (TagResource/UntagResource) que usa el stage.
  statement {
    sid = "ApiGateway"

    actions = [
      "apigateway:GET",
      "apigateway:POST",
      "apigateway:PATCH",
      "apigateway:DELETE",
      "apigateway:PUT",
      "apigateway:TagResource",
      "apigateway:UntagResource",
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:apigateway:${var.region}::/apis",
      "arn:${data.aws_partition.current.partition}:apigateway:${var.region}::/apis/*",
      "arn:${data.aws_partition.current.partition}:apigateway:${var.region}::/tags/*",
    ]
  }

  # Rol de la Lambda. El nombre debe empezar con "<project>-api-".
  statement {
    sid = "IamRoles"

    actions = [
      "iam:GetRole",
      "iam:DeleteRole",
      "iam:UpdateAssumeRolePolicy",
      "iam:PutRolePolicy",
      "iam:GetRolePolicy",
      "iam:DeleteRolePolicy",
      "iam:ListRolePolicies",
      "iam:ListAttachedRolePolicies",
      "iam:ListInstanceProfilesForRole",
      "iam:ListRoleTags",
      "iam:TagRole",
      "iam:UntagRole",
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/${var.project}-api-*",
    ]
  }

  # CreateRole no admite resource-level: se limita por el tag Project,
  # que llega desde default_tags al crear el rol de la Lambda.
  statement {
    sid       = "IamCreateRole"
    actions   = ["iam:CreateRole"]
    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/Project"
      values   = [var.project]
    }
  }

  # PassRole solo para el rol de la Lambda que crea el módulo api.
  statement {
    sid       = "IamPassRole"
    actions   = ["iam:PassRole"]
    resources = ["arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/${var.project}-api-*"]

    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["lambda.amazonaws.com"]
    }
  }

  # Log group de la Lambda. DescribeLogGroups no admite resource-level.
  statement {
    sid = "Logs"

    actions = [
      "logs:CreateLogGroup",
      "logs:DeleteLogGroup",
      "logs:PutRetentionPolicy",
      "logs:DeleteRetentionPolicy",
      "logs:ListTagsForResource",
      "logs:TagResource",
      "logs:UntagResource",
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:logs:${var.region}:${data.aws_caller_identity.current.account_id}:log-group:/aws/lambda/${var.project}-*",
      "arn:${data.aws_partition.current.partition}:logs:${var.region}:${data.aws_caller_identity.current.account_id}:log-group:/aws/lambda/${var.project}-*:*",
    ]
  }

  statement {
    sid       = "LogsDescribe"
    actions   = ["logs:DescribeLogGroups"]
    resources = ["*"]
  }

  # Alarmas del proyecto. DescribeAlarms no admite resource-level.
  statement {
    sid = "CloudWatchAlarms"

    actions = [
      "cloudwatch:PutMetricAlarm",
      "cloudwatch:DeleteAlarms",
      "cloudwatch:SetAlarmState",
      "cloudwatch:ListTagsForResource",
      "cloudwatch:TagResource",
      "cloudwatch:UntagResource",
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:cloudwatch:${var.region}:${data.aws_caller_identity.current.account_id}:alarm:${var.project}-*",
    ]
  }

  statement {
    sid       = "CloudWatchDescribe"
    actions   = ["cloudwatch:DescribeAlarms"]
    resources = ["*"]
  }

  # Topic y suscripción de la alarma.
  statement {
    sid = "Sns"

    actions = [
      "sns:CreateTopic",
      "sns:DeleteTopic",
      "sns:GetTopicAttributes",
      "sns:SetTopicAttributes",
      "sns:ListTagsForResource",
      "sns:TagResource",
      "sns:UntagResource",
      "sns:Subscribe",
      "sns:Unsubscribe",
      "sns:GetSubscriptionAttributes",
      "sns:SetSubscriptionAttributes",
      "sns:ListSubscriptionsByTopic",
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:sns:${var.region}:${data.aws_caller_identity.current.account_id}:${var.project}-*",
    ]
  }
}

resource "aws_iam_role_policy" "deploy" {
  name   = "deploy"
  role   = aws_iam_role.deploy.id
  policy = data.aws_iam_policy_document.deploy.json
}

# ---------------------------------------------------------------------------
# Presupuesto (existe antes de aplicar producción)
# ---------------------------------------------------------------------------

# Budget account-wide de $5. Avisa al 20 % ($1) y al 100 % ($5).
# `budget_email` es obligatorio y llega por `TF_VAR_budget_email` para no
# commitear la dirección en el repo.
resource "aws_budgets_budget" "monthly" {
  name         = "${var.project}-monthly"
  budget_type  = "COST"
  limit_amount = "5"
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  dynamic "notification" {
    for_each = var.budget_email == "" ? [] : [20, 100]

    content {
      comparison_operator        = "GREATER_THAN"
      threshold                  = tostring(notification.value)
      threshold_type             = "PERCENTAGE"
      notification_type          = "ACTUAL"
      subscriber_email_addresses = [var.budget_email]
    }
  }
}
