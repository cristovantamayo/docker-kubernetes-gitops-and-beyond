provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  }
}

provider "github" {
  owner = var.github_owner
  # Autenticação lida automaticamente da variável de ambiente GITHUB_TOKEN (Fine-Grained PAT)
}
