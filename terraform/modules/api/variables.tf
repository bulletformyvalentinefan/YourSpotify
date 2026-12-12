# Entradas del módulo api.

variable "name_prefix" {
  description = "Prefix for resource names."
  type        = string
}

variable "zip_path" {
  description = "Path to the Lambda bootstrap zip."
  type        = string
}

variable "architecture" {
  description = "Lambda architecture: x86_64 in the emulator, arm64 in AWS."
  type        = string
  default     = "x86_64"

  # El emulador corre en el host (amd64); AWS producción usa arm64.
  validation {
    condition     = contains(["x86_64", "arm64"], var.architecture)
    error_message = "architecture must be x86_64 or arm64."
  }
}

variable "memory_size" {
  description = "Lambda memory in MB."
  type        = number
  default     = 256
}

variable "timeout" {
  description = "Lambda timeout in seconds."
  type        = number
  default     = 10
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

variable "tags" {
  description = "Extra tags. Environment tags come from the provider."
  type        = map(string)
  default     = {}
}
