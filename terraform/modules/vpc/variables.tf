variable "environment" {
  description = "Environment name"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
}

variable "use_private_subnet" {
  description = "Create private subnets and place resources there"
  type        = bool
  default     = false
}

variable "create_vpc_endpoints" {
  description = "Create VPC endpoints for SSM, EC2 messages, Bedrock"
  type        = bool
  default     = false
}

variable "create_nat_gateway" {
  description = "Create NAT Gateway for private subnet outbound (e.g. external LLM)"
  type        = bool
  default     = false
}
