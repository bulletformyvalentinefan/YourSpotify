# Salidas del bootstrap.
# `state_bucket_name` y `deploy_role_arn` se cargan en las variables de
# GitHub; el ARN del OIDC y el nombre del budget sirven para verificar.

output "state_bucket_name" {
  description = "S3 bucket for remote Terraform state. Use it in terraform init -backend-config."
  value       = aws_s3_bucket.state.bucket
}

output "deploy_role_arn" {
  description = "IAM role that GitHub Actions assumes through OIDC."
  value       = aws_iam_role.deploy.arn
}

output "oidc_provider_arn" {
  description = "GitHub OIDC provider ARN."
  value       = aws_iam_openid_connect_provider.github.arn
}

output "budget_name" {
  description = "Monthly budget name."
  value       = aws_budgets_budget.monthly.name
}
