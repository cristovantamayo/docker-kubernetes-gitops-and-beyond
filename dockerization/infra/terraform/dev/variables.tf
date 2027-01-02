variable "aws_region" {
  description = "Região AWS onde a infraestrutura será criada"
  type        = string
  default     = "us-east-1"
}

variable "aws_profile" {
  description = "Perfil do AWS CLI usado pelo provider (defina como null em CI/CD via OIDC/IAM Role)"
  type        = string
  default     = "tf014-admin"
}

variable "project_name" {
  description = "Nome base do projeto"
  type        = string
  default     = "restapi"
}

variable "environment" {
  description = "Nome do ambiente"
  type        = string
  default     = "dev"
}

variable "vpc_cidr" {
  description = "Bloco CIDR da VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "Availability Zones para subnets públicas e privadas"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}

variable "public_subnet_cidrs" {
  description = "CIDRs das subnets públicas"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDRs das subnets privadas (RDS)"
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24"]
}

variable "app_port" {
  description = "Porta HTTP da aplicação restapi"
  type        = number
  default     = 8080
}

variable "allowed_app_cidrs" {
  description = "CIDRs autorizados a acessar a API (em dev, considere restringir ao seu IP /32)"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "allowed_ssh_cidrs" {
  description = "CIDRs autorizados para SSH (mantenha vazio para usar apenas SSM Session Manager)"
  type        = list(string)
  default     = []
}

variable "ec2_instance_type" {
  description = "Tipo da instância EC2"
  type        = string
  default     = "t3.micro"
}

variable "ec2_key_name" {
  description = "Nome de Key Pair EC2 existente (opcional; null desabilita chave SSH)"
  type        = string
  default     = null
}

variable "image_tag" {
  description = "Tag da imagem Docker no ECR"
  type        = string
  default     = "latest"
}

variable "app_timezone" {
  description = "Timezone da aplicação"
  type        = string
  default     = "America/Sao_Paulo"
}

variable "db_name" {
  description = "Nome do banco de dados MySQL"
  type        = string
  default     = "docker_to_master"
}

variable "db_username" {
  description = "Usuário master do RDS MySQL"
  type        = string
  default     = "docker"
}

variable "db_instance_class" {
  description = "Classe da instância RDS MySQL"
  type        = string
  default     = "db.t3.micro"
}

variable "db_engine_version" {
  description = "Versão do MySQL no RDS"
  type        = string
  default     = "8.4"
}

variable "github_owner" {
  description = "Usuário ou organização dona do repositório GitHub"
  type        = string
  default     = "cristovantamayo"
}

variable "github_repo_name" {
  description = "Nome do repositório GitHub (sem o owner)"
  type        = string
  default     = "docker-kubernetes-gitops-and-beyond"
}

variable "github_branch" {
  description = "Branch autorizada a assumir a IAM Role via OIDC"
  type        = string
  default     = "main"
}

variable "create_github_oidc_provider" {
  description = "Cria o OIDC Provider do GitHub na conta (defina false se já existir na conta AWS)"
  type        = bool
  default     = true
}
