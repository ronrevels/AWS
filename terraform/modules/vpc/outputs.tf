output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "VPC CIDR block"
  value       = aws_vpc.main.cidr_block
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "Private subnet IDs (empty if not used)"
  value       = var.use_private_subnet ? aws_subnet.private[*].id : []
}

output "ssm_vpc_endpoint_id" {
  description = "SSM VPC endpoint ID (for reference; SSM uses private DNS when enabled)"
  value       = var.create_vpc_endpoints ? aws_vpc_endpoint.ssm[0].id : null
}
