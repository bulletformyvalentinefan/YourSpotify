# Entradas del módulo s3-bucket.

variable "bucket_prefix" {
  description = "Prefix for the S3 bucket name. AWS appends a random suffix."
  type        = string

  # El prefijo + sufijo aleatorio debe entrar en el límite de 63 caracteres
  # del nombre de bucket S3.
  validation {
    condition     = length(var.bucket_prefix) <= 37
    error_message = "bucket_prefix must be 37 characters or fewer."
  }
}

variable "force_destroy" {
  description = "Delete all objects and versions when destroying. True is safe for this reproducible site."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Extra tags for the bucket. Environment tags come from the provider."
  type        = map(string)
  default     = {}
}
