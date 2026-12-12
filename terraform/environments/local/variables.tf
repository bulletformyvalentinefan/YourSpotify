# Entradas del entorno local.

variable "region" {
  description = "AWS region. El emulador usa us-east-1."
  type        = string
  default     = "us-east-1"
}

variable "emulator_endpoint" {
  description = "Base URL of the local AWS Emulator."
  type        = string
  default     = "https://127.0.0.1:9297"
}

variable "bucket_prefix" {
  description = "Prefix for the S3 bucket name."
  type        = string
}

variable "force_destroy" {
  description = "Delete all objects when destroying the bucket."
  type        = bool
  default     = true
}

variable "name_prefix" {
  description = "Prefix for resource names."
  type        = string
}

variable "lambda_zip" {
  description = "Path to the Lambda zip for this environment."
  type        = string
}

variable "lambda_architecture" {
  description = "Lambda architecture. Local uses x86_64 because the emulator runs on the host."
  type        = string
  default     = "x86_64"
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
  description = "Email for alarm notifications. Empty disables the subscription."
  type        = string
  default     = ""
}
