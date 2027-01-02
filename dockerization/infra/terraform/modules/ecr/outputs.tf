output "repository_url" {
  description = "URL completa do repositório ECR"
  value       = aws_ecr_repository.this.repository_url
}

output "repository_arn" {
  description = "ARN do repositório ECR"
  value       = aws_ecr_repository.this.arn
}

output "repository_name" {
  description = "Nome do repositório ECR"
  value       = aws_ecr_repository.this.name
}
