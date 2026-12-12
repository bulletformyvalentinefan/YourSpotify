# Root module del bootstrap.
#
# Se aplica una sola vez con credenciales de admin. No tiene backend: el state
# local es la única referencia a los recursos que crea. Versiones mínimas:
# Terraform 1.10 (por `use_lockfile` en producción) y AWS provider 6.x.

terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}
