variable "repository_name" {
  description = "Nome do repositório ECR"
  type        = string
}

variable "image_tag_mutability" {
  description = "Mutabilidade das tags no ECR (MUTABLE ou IMMUTABLE)"
  type        = string
  default     = "MUTABLE"
}

variable "max_image_count" {
  description = "Quantidade máxima de imagens retidas pela lifecycle policy"
  type        = number
  default     = 5
}

variable "force_delete" {
  description = "Permite destruir o repositório mesmo contendo imagens (útil em dev)"
  type        = bool
  default     = true
}
