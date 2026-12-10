variable "region" {
  description = "AWS region for the bootstrap resources."
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Project name used in resource names and tags."
  type        = string
  default     = "yourspotify"
}

variable "github_repository" {
  description = "GitHub repository allowed to assume the deploy role, as owner/repo."
  type        = string
  default     = "bulletformyvalentinefan/yourspotify"
}

variable "budget_email" {
  description = "Email for budget alerts. Leave empty to create the budget without notifications."
  type        = string
  default     = ""
}
