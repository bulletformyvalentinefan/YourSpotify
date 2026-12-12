# Composición del entorno local.
#
# Orden lógico, aunque Terraform lo deduce por referencias:
#   s3  -> edge
#   api -> edge, observability
#
# `edge` recibe el bucket y el host/path de la API; `observability` recibe el
# nombre de la función. Los módulos no saben que están en el emulador.

module "s3" {
  source = "../../modules/s3-bucket"

  bucket_prefix = var.bucket_prefix
  force_destroy = var.force_destroy
}

module "api" {
  source = "../../modules/api"

  name_prefix    = var.name_prefix
  zip_path       = var.lambda_zip
  architecture   = var.lambda_architecture
  throttle_burst = var.throttle_burst
  throttle_rate  = var.throttle_rate
}

module "edge" {
  source = "../../modules/edge"

  name_prefix                 = var.name_prefix
  bucket_id                   = module.s3.bucket_name
  bucket_arn                  = module.s3.bucket_arn
  bucket_regional_domain_name = module.s3.bucket_regional_domain_name
  api_domain                  = module.api.api_host
  api_origin_path             = module.api.api_origin_path
}

module "observability" {
  source = "../../modules/observability"

  name_prefix   = var.name_prefix
  function_name = module.api.function_name
  alarm_email   = var.alarm_email
}
