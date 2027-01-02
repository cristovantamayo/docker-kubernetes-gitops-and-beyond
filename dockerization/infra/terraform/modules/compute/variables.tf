variable "project_name" {
  description = "Nome base do projeto"
  type        = string
}

variable "environment" {
  description = "Ambiente de implantação"
  type        = string
}

variable "aws_region" {
  description = "Região AWS onde ECR e Secrets Manager residem"
  type        = string
}

variable "public_subnet_id" {
  description = "ID da subnet pública onde a instância EC2 será lançada"
  type        = string
}

variable "ec2_security_group_id" {
  description = "ID do Security Group da instância EC2"
  type        = string
}

variable "instance_type" {
  description = "Tipo da instância EC2"
  type        = string
  default     = "t3.micro"
}

variable "root_volume_size" {
  description = "Tamanho do volume EBS root (gp3) em GB"
  type        = number
  default     = 20
}

variable "key_name" {
  description = "Nome do Key Pair EC2 (opcional; prefira SSM Session Manager)"
  type        = string
  default     = null
}

variable "ecr_repository_url" {
  description = "URL do repositório ECR da imagem restapi"
  type        = string
}

variable "image_tag" {
  description = "Tag da imagem Docker a ser implantada"
  type        = string
  default     = "latest"
}

variable "app_port" {
  description = "Porta externa exposta na EC2"
  type        = number
  default     = 8080
}

variable "app_timezone" {
  description = "Timezone da aplicação (TZ)"
  type        = string
  default     = "America/Sao_Paulo"
}

variable "db_secret_arn" {
  description = "ARN do segredo no AWS Secrets Manager com as credenciais do RDS"
  type        = string
}
