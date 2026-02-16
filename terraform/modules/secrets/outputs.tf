output "secret_arn" {
  description = "ARN of the Secrets Manager secret for external LLM / channel tokens"
  value       = aws_secretsmanager_secret.openclaw.arn
}

output "secret_name" {
  description = "Name of the secret"
  value       = aws_secretsmanager_secret.openclaw.name
}
