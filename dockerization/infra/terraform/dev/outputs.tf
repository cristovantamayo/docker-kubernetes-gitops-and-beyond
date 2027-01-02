output "ecr_repository_url" {
  description = "URL do repositório ECR para push da imagem restapi"
  value       = module.ecr.repository_url
}

output "ec2_instance_id" {
  description = "ID da instância EC2"
  value       = module.compute.instance_id
}

output "ec2_public_ip" {
  description = "Elastic IP público da aplicação"
  value       = module.compute.public_ip
}

output "api_base_url" {
  description = "URL base da restapi"
  value       = "http://${module.compute.public_ip}:${var.app_port}"
}

output "swagger_ui_url" {
  description = "URL do Swagger UI (público para validação)"
  value       = "http://${module.compute.public_ip}:${var.app_port}/swagger-ui/index.html"
}

output "rds_endpoint" {
  description = "Endpoint privado do RDS MySQL"
  value       = module.rds.db_endpoint
}

output "db_secret_arn" {
  description = "ARN do segredo no AWS Secrets Manager"
  value       = module.rds.db_secret_arn
}

output "ssm_connect_command" {
  description = "Comando para abrir sessão na EC2 sem SSH via AWS SSM"
  value       = "aws ssm start-session${var.aws_profile != null ? " --profile ${var.aws_profile}" : ""} --region ${var.aws_region} --target ${module.compute.instance_id}"
}

output "remote_deploy_command" {
  description = "Comando para atualizar o container na EC2 via AWS SSM Run Command"
  value       = "aws ssm send-command${var.aws_profile != null ? " --profile ${var.aws_profile}" : ""} --region ${var.aws_region} --instance-ids ${module.compute.instance_id} --document-name AWS-RunShellScript --parameters 'commands=[\"sudo /opt/restapi/deploy.sh\"]'"
}

output "github_actions_role_arn" {
  description = "ARN da IAM Role OIDC para cadastrar no secret AWS_ROLE_ARN do GitHub"
  value       = module.github_oidc.role_arn
}
