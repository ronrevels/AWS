output "cloudtrail_arn" {
  description = "CloudTrail trail ARN"
  value       = var.cloudtrail_enabled ? aws_cloudtrail.main[0].arn : null
}

output "cloudtrail_s3_bucket" {
  description = "S3 bucket used by CloudTrail"
  value       = var.cloudtrail_enabled ? aws_s3_bucket.cloudtrail[0].id : null
}

output "flow_logs_log_group" {
  description = "CloudWatch Log group for VPC Flow Logs"
  value       = var.vpc_flow_logs_enabled ? aws_cloudwatch_log_group.flow_logs[0].name : null
}
