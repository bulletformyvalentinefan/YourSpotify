# Entradas del bootstrap.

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

# GitHub activa "immutable subject" por defecto en repos nuevos: el `sub` del
# token incluye los IDs de owner/repo (`@206936559`, `@1491397525`). Si el repo
# se transfiere o se recrea, este prefijo cambia y hay que actualizarlo.
variable "github_subject_prefix" {
  description = "Immutable OIDC subject prefix for this repository."
  type        = string
  default     = "repo:bulletformyvalentinefan@206936559/yourspotify@1491397525"
}

# Obligatorio: se pasa por `TF_VAR_budget_email` para no commitear el correo.
variable "budget_email" {
  description = "Required. Email for budget alerts. Pass it through TF_VAR_budget_email; do not commit the address."
  type        = string
}
