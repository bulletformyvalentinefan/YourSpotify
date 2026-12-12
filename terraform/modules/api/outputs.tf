# Salidas del módulo api.

output "function_name" {
  description = "Lambda function name."
  value       = aws_lambda_function.this.function_name
}

output "function_arn" {
  description = "Lambda function ARN."
  value       = aws_lambda_function.this.arn
}

output "api_endpoint" {
  description = "HTTP API invoke URL."
  value       = aws_apigatewayv2_api.this.api_endpoint
}

output "api_domain" {
  description = "HTTP API host, without scheme or path."
  value       = local.api_parts[0]
}

# CloudFront no acepta puerto en `domain_name`; en el emulador el host viene
# con `:puerto`, así que esta salida lo quita.
output "api_host" {
  description = "HTTP API host without port, for CloudFront."
  value       = split(":", local.api_parts[0])[0]
}

# En AWS real queda vacío. En el emulador conserva `/_aws/execute-api/...`
# como `origin_path` de CloudFront.
output "api_origin_path" {
  description = "Path prefix for the API origin. Empty in real AWS."
  value       = length(local.api_parts) > 1 ? "/${join("/", slice(local.api_parts, 1, length(local.api_parts)))}" : ""
}

output "log_group_name" {
  description = "CloudWatch log group name."
  value       = aws_cloudwatch_log_group.this.name
}
