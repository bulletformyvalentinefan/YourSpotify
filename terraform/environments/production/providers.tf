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
