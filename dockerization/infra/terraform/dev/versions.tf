terraform {
  required_version = ">= 1.17.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.7"
    }
    github = {
      source  = "integrations/github"
      version = "~> 6.13"
    }
  }

  # Descomente após criar um bucket S3 dedicado para state remoto:
  # backend "s3" {
  #   bucket       = "seu-bucket-terraform-state"
  #   key          = "restapi/dev/terraform.tfstate"
  #   region       = "us-east-1"
  #   encrypt      = true
  #   use_lockfile = true
  # }
}
