# Entradas del módulo edge.

variable "name_prefix" {
  description = "Prefix for resource names."
  type        = string
}

variable "bucket_id" {
  description = "S3 bucket name."
  type        = string
}

variable "bucket_arn" {
  description = "S3 bucket ARN."
  type        = string
}

variable "bucket_regional_domain_name" {
  description = "S3 regional domain name for the CloudFront origin."
  type        = string
}

variable "api_domain" {
  description = "HTTP API host for the CloudFront origin."
  type        = string
}

# Solo el emulador devuelve un path en el endpoint de API Gateway.
variable "api_origin_path" {
  description = "Path prefix for the API origin. Empty in real AWS."
  type        = string
  default     = ""
}

# Debe quedar por debajo de los ~15 min que dura el token del preview de Deezer.
variable "api_cache_ttl" {
  description = "API cache TTL in seconds. Must stay below the 15-minute preview token."
  type        = number
  default     = 300
}

variable "tags" {
  description = "Extra tags. Environment tags come from the provider."
  type        = map(string)
  default     = {}
}
