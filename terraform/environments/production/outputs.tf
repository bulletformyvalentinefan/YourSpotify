output "bucket_name" {
  value = module.s3.bucket_name
}

output "bucket_arn" {
  value = module.s3.bucket_arn
}

output "bucket_regional_domain_name" {
  value = module.s3.bucket_regional_domain_name
}

output "function_name" {
  value = module.api.function_name
}

output "api_endpoint" {
  value = module.api.api_endpoint
}

output "api_domain" {
  value = module.api.api_domain
}

output "api_origin_path" {
  value = module.api.api_origin_path
}

output "distribution_id" {
  value = module.edge.distribution_id
}

output "distribution_domain_name" {
  value = module.edge.distribution_domain_name
}

output "alarms_topic_arn" {
  value = module.observability.topic_arn
}
