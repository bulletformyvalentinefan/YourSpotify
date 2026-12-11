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
