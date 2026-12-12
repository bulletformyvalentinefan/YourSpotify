# Entradas del módulo observability.

variable "name_prefix" {
  description = "Prefix for resource names."
  type        = string
}

variable "function_name" {
  description = "Lambda function to monitor."
  type        = string
}

variable "alarm_email" {
  description = "Email for alarm notifications. Empty disables the subscription."
  type        = string
  default     = ""
}

variable "tags" {
  description = "Extra tags. Environment tags come from the provider."
  type        = map(string)
  default     = {}
}
