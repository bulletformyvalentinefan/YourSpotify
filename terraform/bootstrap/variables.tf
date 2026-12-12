variable "region" {
  description = "AWS region for the bootstrap resources."
  type        = string
  default     = "us-east-2"
}

variable "project" {
  description = "Project name used in resource names and tags."
  type        = string
  default     = "yourspotify"
}

variable "github_subject_prefix" {
  description = "Immutable OIDC subject prefix for this repository."
  type        = string
  default     = "repo:bulletformyvalentinefan@206936559/yourspotify@1491397525"
}

variable "budget_email" {
  description = "Required. Email for budget alerts. Pass it through TF_VAR_budget_email; do not commit the address."
  type        = string
}
