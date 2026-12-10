provider "aws" {
  region = var.region

  # Emulador local
  s3_use_path_style           = true
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
  skip_region_validation      = true

  endpoints {
    s3           = var.emulator_endpoint
    lambda       = var.emulator_endpoint
    apigatewayv2 = var.emulator_endpoint
    iam          = var.emulator_endpoint
    logs         = var.emulator_endpoint
    cloudfront   = var.emulator_endpoint
    sns          = var.emulator_endpoint
    cloudwatch   = var.emulator_endpoint
  }

  default_tags {
    tags = {
      Project     = "yourspotify"
      Environment = "local"
      ManagedBy   = "terraform"
    }
  }
}