# Provider real de AWS.
#
# Sin endpoints ni skip flags: estas son las credenciales del rol OIDC en
# GitHub Actions (o las locales para un apply manual). Los tags del entorno
# se aplican a todos los recursos que soportan tags.

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project     = "yourspotify"
      Environment = "production"
      ManagedBy   = "terraform"
    }
  }
}
