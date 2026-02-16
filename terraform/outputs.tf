output "instance_id" {
  description = "EC2 instance ID for OpenClaw"
  value       = module.openclaw.instance_id
}

output "ssm_connect_command" {
  description = "AWS CLI command to connect via SSM Session Manager (no SSH)"
  value       = "aws ssm start-session --target ${module.openclaw.instance_id} --region ${var.aws_region}"
}

output "port_forward_command" {
  description = "AWS CLI command to port-forward Web UI (run and open http://localhost:18789/?token=...)"
  value       = "aws ssm start-session --target ${module.openclaw.instance_id} --region ${var.aws_region} --document-name AWS-StartPortForwardingSession --parameters '{\"portNumber\":[\"18789\"],\"localPortNumber\":[\"18789\"]}'"
}

output "secret_arn" {
  description = "Secrets Manager secret ARN for external LLM / channel tokens (set secret value manually)"
  value       = var.use_external_llm ? module.secrets[0].secret_arn : null
}

output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

output "cloudtrail_arn" {
  description = "CloudTrail trail ARN (if enabled)"
  value       = length(module.audit) > 0 && var.enable_cloudtrail ? module.audit[0].cloudtrail_arn : null
}
