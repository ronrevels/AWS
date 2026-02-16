variable "aws_region" {
  description = "AWS region for all resources"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Environment name (e.g. openclaw-dev)"
  type        = string
  default     = "openclaw"
}

variable "instance_type" {
  description = "EC2 instance type for OpenClaw (e.g. t4g.small, t3.small)"
  type        = string
  default     = "t4g.small"
}

variable "root_volume_size_gb" {
  description = "Root EBS volume size in GB"
  type        = number
  default     = 30
}

variable "use_bedrock" {
  description = "Use Amazon Bedrock for LLM (IAM-only, no API keys)"
  type        = bool
  default     = true
}

variable "use_external_llm" {
  description = "Support external LLM via Secrets Manager (OpenAI/Anthropic/DeepSeek)"
  type        = bool
  default     = false
}

variable "create_vpc_endpoints" {
  description = "Create VPC endpoints for SSM, EC2 messages, and Bedrock (private networking)"
  type        = bool
  default     = false
}

variable "use_private_subnet" {
  description = "Place EC2 in private subnet (requires NAT for external LLM or updates)"
  type        = bool
  default     = false
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "enable_cloudtrail" {
  description = "Create a CloudTrail trail for API audit logging"
  type        = bool
  default     = true
}

variable "enable_flow_logs" {
  description = "Enable VPC Flow Logs (to CloudWatch or S3)"
  type        = bool
  default     = true
}

variable "flow_logs_retention_days" {
  description = "CloudWatch Logs retention for VPC Flow Logs (days)"
  type        = number
  default     = 7
}

# Backend: use -backend-config or tfvars; example in terraform.tfvars.example
# backend "s3" { bucket = "..."; key = "..."; dynamodb_table = "..."; region = "..." }

variable "bedrock_model_id" {
  description = "Bedrock model ID when use_bedrock is true (e.g. anthropic.claude-3-5-sonnet)"
  type        = string
  default     = "anthropic.claude-3-5-sonnet-20241022-v2:0"
}

variable "allowed_ssh_cidr" {
  description = "CIDR allowed for SSH (set to 127.0.0.1/32 to disable SSH; SSM-only recommended)"
  type        = string
  default     = "127.0.0.1/32"
}
