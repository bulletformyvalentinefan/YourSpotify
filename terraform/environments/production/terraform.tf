# Root module de producción.
#
# Backend S3 parcial: el bucket se pasa con
# `terraform init -backend-config="bucket=<state_bucket>"` para no hardcodear
# un nombre global en el repo. `use_lockfile` usa el lock nativo de S3
# (Terraform >= 1.10); no hace falta DynamoDB.
#
# La región es us-east-2 porque es la home region del project de AWS; la SCP
# del project bloquea recursos regionales fuera de ella.

terraform {
  required_version = ">= 1.10.0"

  backend "s3" {
    key          = "production/terraform.tfstate"
    region       = "us-east-2"
    use_lockfile = true
    encrypt      = true
  }

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}
