variable "region" {
  description = "AWS region."
  type        = string
  default     = "us-east-2"
}

variable "name_prefix" {
  description = "Prefix for resource names. Must be yourspotify so the deploy role policy matches."
  type        = string
}

variable "bucket_prefix" {
  description = "Prefix for the S3 site bucket."
  type        = string
}

variable "force_destroy" {
  description = "Delete all objects when destroying the bucket. True is safe here because the site is reproducible."
  type        = bool
  default     = true
}

variable "lambda_zip" {
  description = "Path to the arm64 Lambda zip."
  type        = string
}

variable "lambda_architecture" {
  description = "Lambda architecture."
  type        = string
  default     = "arm64"
}

variable "throttle_burst" {
  description = "API Gateway burst limit."
  type        = number
  default     = 10
}

variable "throttle_rate" {
  description = "API Gateway steady-state requests per second."
  type        = number
  default     = 5
}

variable "alarm_email" {
  description = "Email for CloudWatch alarm notifications. Empty disables the subscription."
  type        = string
  default     = ""
}
