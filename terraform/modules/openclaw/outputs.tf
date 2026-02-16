output "instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.openclaw.id
}

output "security_group_id" {
  description = "Security group ID for OpenClaw"
  value       = aws_security_group.openclaw.id
}
