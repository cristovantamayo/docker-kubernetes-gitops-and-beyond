output "instance_id" {
  description = "ID da instância EC2"
  value       = aws_instance.this.id
}

output "instance_arn" {
  description = "ARN da instância EC2"
  value       = aws_instance.this.arn
}

output "public_ip" {
  description = "Elastic IP público da instância EC2"
  value       = aws_eip.this.public_ip
}

output "public_dns" {
  description = "DNS público da instância EC2"
  value       = aws_eip.this.public_dns
}

output "iam_role_arn" {
  description = "ARN da IAM Role associada à EC2"
  value       = aws_iam_role.ec2.arn
}
