variable "environment" {
  description = "Environment name"
  type        = string
}

variable "aws_region" {
  description = "AWS region"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
}

variable "root_volume_size_gb" {
  description = "Root EBS volume size in GB"
  type        = number
}

variable "use_bedrock" {
  description = "Use Amazon Bedrock for LLM"
  type        = bool
}

variable "use_external_llm" {
  description = "Use external LLM via Secrets Manager"
  type        = bool
}

variable "bedrock_model_id" {
  description = "Bedrock model ID"
  type        = string
  default     = "anthropic.claude-3-5-sonnet-20241022-v2:0"
}

variable "allowed_ssh_cidr" {
  description = "CIDR allowed for SSH (use 127.0.0.1/32 for SSM-only)"
  type        = string
}

variable "subnet_id" {
  description = "Subnet ID for EC2"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID"
  type        = string
}

variable "vpc_cidr" {
  description = "VPC CIDR block"
  type        = string
}

variable "create_vpc_endpoints" {
  description = "Whether VPC endpoints are in use (affects user data if needed)"
  type        = bool
  default     = false
}

variable "ssm_vpc_endpoint_id" {
  description = "SSM VPC endpoint ID (unused for logic; endpoints use private DNS)"
  type        = string
  default     = null
}

variable "secrets_manager_secret_arn" {
  description = "ARN of Secrets Manager secret for external LLM (when use_external_llm is true)"
  type        = string
  default     = null
}
