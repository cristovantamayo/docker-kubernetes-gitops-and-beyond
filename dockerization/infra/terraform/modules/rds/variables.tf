variable "project_name" {
  description = "Nome base do projeto"
  type        = string
}

variable "environment" {
  description = "Ambiente de implantação"
  type        = string
}

variable "private_subnet_ids" {
  description = "IDs das subnets privadas (mínimo 2 AZs) para o DB Subnet Group"
  type        = list(string)
}

variable "rds_security_group_id" {
  description = "ID do Security Group associado ao RDS"
  type        = string
}

variable "engine_version" {
  description = "Versão do MySQL no RDS (alinhada ao mysql:8.4 do docker-compose)"
  type        = string
  default     = "8.4"
}

variable "instance_class" {
  description = "Classe da instância RDS"
  type        = string
  default     = "db.t3.micro"
}

variable "allocated_storage" {
  description = "Armazenamento inicial em GB"
  type        = number
  default     = 20
}

variable "max_allocated_storage" {
  description = "Limite de storage autoscaling em GB"
  type        = number
  default     = 50
}

variable "db_name" {
  description = "Nome do schema inicial criado no RDS"
  type        = string
  default     = "docker_to_master"
}

variable "db_username" {
  description = "Usuário master do RDS MySQL"
  type        = string
  default     = "docker"
}

variable "multi_az" {
  description = "Habilitar Multi-AZ (recomendado em produção, false em dev para reduzir custo)"
  type        = bool
  default     = false
}

variable "backup_retention_period" {
  description = "Dias de retenção de backup automático"
  type        = number
  default     = 1
}

variable "skip_final_snapshot" {
  description = "Pular snapshot final ao destruir (true em dev, false em prod)"
  type        = bool
  default     = true
}

variable "deletion_protection" {
  description = "Proteção contra deleção acidental da instância RDS"
  type        = bool
  default     = false
}

variable "secret_recovery_window_days" {
  description = "Janela de recuperação do Secrets Manager (0 em dev para permitir recriação imediata)"
  type        = number
  default     = 0
}

variable "db_password_version" {
  description = "Versão da senha write-only (incremente para rotacionar a senha no RDS e no Secrets Manager sem gravar no state)"
  type        = number
  default     = 1
}
