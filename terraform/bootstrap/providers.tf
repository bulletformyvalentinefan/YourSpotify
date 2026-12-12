# Provider real de AWS para el bootstrap.
# Los tags del bootstrap identifican los recursos de control (state, rol,
# OIDC, budget) y no se mezclan con los de producción.

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = var.project
      ManagedBy = "terraform"
      Component = "bootstrap"
    }
  }
}
