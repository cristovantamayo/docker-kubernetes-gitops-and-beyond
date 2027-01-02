variable "project_name" {
  description = "Nome base do projeto usado para nomeação de recursos"
  type        = string
}

variable "environment" {
  description = "Ambiente de implantação (ex: dev, staging, prod)"
  type        = string
}

variable "vpc_cidr" {
  description = "Bloco CIDR principal da VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "Lista de Availability Zones (mínimo 2 para RDS Subnet Group)"
  type        = list(string)
}

variable "public_subnet_cidrs" {
  description = "CIDRs das subnets públicas"
  type        = list(string)
}

variable "private_subnet_cidrs" {
  description = "CIDRs das subnets privadas (RDS)"
  type        = list(string)
}

variable "app_port" {
  description = "Porta exposta pela aplicação restapi"
  type        = number
  default     = 8080
}

variable "allowed_app_cidrs" {
  description = "Lista de CIDRs autorizados a acessar a porta da aplicação"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "allowed_ssh_cidrs" {
  description = "Lista de CIDRs autorizados para SSH (vazio por padrão; prefira SSM Session Manager)"
  type        = list(string)
  default     = []
}
