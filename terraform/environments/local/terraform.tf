# Root module del entorno local.
#
# Usa el AWS Emulator, no AWS real. El state es local y efímero: si el
# emulador se reinicia, hay que borrar `terraform.tfstate*` y volver a aplicar.
# No hay backend remoto a propósito.

terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}
