output "oidc_provider_arn" {
  description = "ARN do OIDC Provider do GitHub Actions"
  value       = local.oidc_provider_arn
}

output "role_arn" {
  description = "ARN da IAM Role para configurar no secret AWS_ROLE_ARN do GitHub Actions"
  value       = aws_iam_role.github_actions.arn
}

output "role_name" {
  description = "Nome da IAM Role do GitHub Actions"
  value       = aws_iam_role.github_actions.name
}
