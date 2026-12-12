# API de búsqueda.
#
# Agrupa todo lo necesario para exponer `GET /api/search`:
# log group, rol de ejecución, lambda, HTTP API y permiso de invocación.
# El módulo no configura providers ni backend; eso es responsabilidad del root.

locals {
  function_name  = "${var.name_prefix}-api"
  log_group_name = "/aws/lambda/${local.function_name}"

  # El emulador devuelve un endpoint con path (`/_aws/execute-api/...`);
  # AWS real devuelve solo el host. Separamos host y path para que `edge`
  # pueda usarlos como origen de CloudFront en ambos casos.
  api_endpoint_no_scheme = trimprefix(trimprefix(aws_apigatewayv2_api.this.api_endpoint, "https://"), "http://")
  api_parts              = split("/", local.api_endpoint_no_scheme)
}

# Se crea explícitamente para que exista antes que la Lambda y para que el rol
# solo pueda escribir en este log group.
resource "aws_cloudwatch_log_group" "this" {
  name              = local.log_group_name
  retention_in_days = 14
  tags              = var.tags
}

data "aws_iam_policy_document" "assume_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "this" {
  name               = "${local.function_name}-role"
  assume_role_policy = data.aws_iam_policy_document.assume_role.json
  tags               = var.tags
}

# Mínimo privilegio: la Lambda solo puede crear streams y escribir logs en su
# propio log group. No crea el grupo (ya existe) ni toca otros recursos.
data "aws_iam_policy_document" "logs" {
  statement {
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]
    resources = ["${aws_cloudwatch_log_group.this.arn}:*"]
  }
}

resource "aws_iam_role_policy" "logs" {
  name   = "logs"
  role   = aws_iam_role.this.id
  policy = data.aws_iam_policy_document.logs.json
}

resource "aws_lambda_function" "this" {
  function_name = local.function_name
  role          = aws_iam_role.this.arn

  # Runtime custom: el zip contiene un binario Linux llamado `bootstrap`.
  # Local usa x86_64 (host del emulador) y producción arm64.
  runtime       = "provided.al2023"
  handler       = "bootstrap"
  architectures = [var.architecture]

  # El zip se genera antes del plan con `make zip` (o `make zip-local`).
  filename         = var.zip_path
  source_code_hash = filebase64sha256(var.zip_path)

  memory_size = var.memory_size
  timeout     = var.timeout
  tags        = var.tags

  # El log group y la policy deben existir antes que la función para que
  # Lambda no intente crear su propio grupo con permisos más amplios.
  depends_on = [
    aws_cloudwatch_log_group.this,
    aws_iam_role_policy.logs,
  ]
}

resource "aws_apigatewayv2_api" "this" {
  name          = "${var.name_prefix}-api"
  protocol_type = "HTTP"
  tags          = var.tags
}

# AWS_PROXY: API Gateway le pasa el evento HTTP completo a Lambda y devuelve
# su respuesta sin transformarla. Payload 2.0 es el que entiende el handler Go.
resource "aws_apigatewayv2_integration" "this" {
  api_id                 = aws_apigatewayv2_api.this.id
  integration_type       = "AWS_PROXY"
  integration_uri        = aws_lambda_function.this.invoke_arn
  payload_format_version = "2.0"
}

# La ruta conserva `/api/search` porque CloudFront reenvía el path completo.
resource "aws_apigatewayv2_route" "search" {
  api_id    = aws_apigatewayv2_api.this.id
  route_key = "GET /api/search"
  target    = "integrations/${aws_apigatewayv2_integration.this.id}"
}

# `$default` es el stage de una HTTP API. El throttle protege la cuota de
# Deezer (50 requests / 5 s por IP) y el costo de Lambda.
resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.this.id
  name        = "$default"
  auto_deploy = true

  default_route_settings {
    throttling_burst_limit = var.throttle_burst
    throttling_rate_limit  = var.throttle_rate
  }

  tags = var.tags
}

# Solo esta API y esta ruta pueden invocar la función.
resource "aws_lambda_permission" "api" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.this.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.this.execution_arn}/*/GET/api/search"
}
