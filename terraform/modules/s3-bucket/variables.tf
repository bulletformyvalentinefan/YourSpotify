variable "bucket_prefix" {
  description = "Prefix for the S3 bucket name. AWS appends a random suffix."
  type        = string

  validation {
    condition     = length(var.bucket_prefix) <= 37
    error_message = "bucket_prefix must be 37 characters or fewer."
  }
}

variable "force_destroy" {
  description = "Delete all objects when destroying the bucket. Use true only in local."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Extra tags for the bucket. Environment tags come from the provider."
  type        = map(string)
  default     = {}
}