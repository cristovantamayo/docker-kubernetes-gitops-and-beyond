variable "project_name" {
  description = "Nome base do projeto"
  type        = string
}

variable "environment" {
  description = "Ambiente de implantação"
  type        = string
}

variable "aws_region" {
  description = "Região AWS do documento SSM"
  type        = string
}

variable "github_owner" {
  description = "Usuário ou organização dona do repositório GitHub"
  type        = string
}

variable "github_repo_name" {
  description = "Nome do repositório GitHub (sem o owner) autorizado a assumir a Role e receber secrets/variables"
  type        = string
}

variable "github_branch" {
  description = "Branch exata autorizada na Trust Policy OIDC"
  type        = string
  default     = "main"
}

variable "create_oidc_provider" {
  description = "Cria o OIDC Provider do GitHub na conta AWS (defina false se já existir na conta)"
  type        = bool
  default     = true
}

variable "ecr_repository_arn" {
  description = "ARN do repositório ECR onde o workflow fará push"
  type        = string
}

variable "ec2_instance_arn" {
  description = "ARN da instância EC2 onde o workflow disparará o deploy via SSM"
  type        = string
}

variable "ec2_instance_id" {
  description = "ID da instância EC2 gravado automaticamente na variable EC2_INSTANCE_ID do GitHub Actions"
  type        = string
}
