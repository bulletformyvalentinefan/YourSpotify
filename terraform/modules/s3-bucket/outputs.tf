# Salidas del módulo s3-bucket.
# `edge` usa el nombre/ARN para la bucket policy y el dominio regional como
# origen de CloudFront.

output "bucket_name" {
  description = "Name of the created S3 bucket."
  value       = aws_s3_bucket.this.bucket
}

output "bucket_arn" {
  description = "ARN of the created S3 bucket."
  value       = aws_s3_bucket.this.arn
}

output "bucket_regional_domain_name" {
  description = "Regional domain name used as the CloudFront origin."
  value       = aws_s3_bucket.this.bucket_regional_domain_name
}
