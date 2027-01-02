output "db_endpoint" {
  description = "Endpoint completo do RDS (host:port)"
  value       = aws_db_instance.this.endpoint
}

output "db_address" {
  description = "Hostname DNS do RDS"
  value       = aws_db_instance.this.address
}

output "db_port" {
  description = "Porta do RDS MySQL"
  value       = aws_db_instance.this.port
}

output "db_name" {
  description = "Nome do banco de dados criado"
  value       = aws_db_instance.this.db_name
}

output "db_secret_arn" {
  description = "ARN do segredo no Secrets Manager contendo credenciais do RDS"
  value       = aws_secretsmanager_secret.db.arn
}

output "db_secret_name" {
  description = "Nome do segredo no Secrets Manager"
  value       = aws_secretsmanager_secret.db.name
}
