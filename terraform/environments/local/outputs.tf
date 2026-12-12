# Salidas del entorno local.
# Sirven para verificar el apply y para probar el data plane parcial del
# emulador (S3/CloudFront estático).

output "bucket_name" {
  description = "S3 site bucket name."
  value       = module.s3.bucket_name
}

output "bucket_arn" {
  description = "S3 site bucket ARN."
  value       = module.s3.bucket_arn
}

output "bucket_regional_domain_name" {
  description = "S3 regional domain used as CloudFront origin."
  value       = module.s3.bucket_regional_domain_name
}

output "function_name" {
  description = "Lambda function name."
  value       = module.api.function_name
}

output "api_endpoint" {
  description = "HTTP API invoke URL."
  value       = module.api.api_endpoint
}

output "api_domain" {
  description = "HTTP API host."
  value       = module.api.api_domain
}

output "api_origin_path" {
  description = "HTTP API origin path for CloudFront (emulator only)."
  value       = module.api.api_origin_path
}

output "distribution_id" {
  description = "CloudFront distribution ID."
  value       = module.edge.distribution_id
}

output "distribution_domain_name" {
  description = "CloudFront domain name."
  value       = module.edge.distribution_domain_name
}

output "alarms_topic_arn" {
  description = "SNS topic for alarm notifications."
  value       = module.observability.topic_arn
}
