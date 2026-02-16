terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Uncomment and configure for remote state (recommended for team use)
  # backend "s3" {}
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "openclaw"
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}

# ------------------------------------------------------------------------------
# VPC and networking
# ------------------------------------------------------------------------------
module "vpc" {
  source = "./modules/vpc"

  environment          = var.environment
  vpc_cidr             = var.vpc_cidr
  use_private_subnet   = var.use_private_subnet
  create_vpc_endpoints = var.create_vpc_endpoints
  create_nat_gateway   = var.use_private_subnet # NAT only when using private subnet (e.g. external LLM)
}

# ------------------------------------------------------------------------------
# Audit: CloudTrail and VPC Flow Logs
# ------------------------------------------------------------------------------
module "audit" {
  source = "./modules/audit"

  count = var.enable_cloudtrail || var.enable_flow_logs ? 1 : 0

  environment            = var.environment
  vpc_id                 = module.vpc.vpc_id
  vpc_flow_logs_enabled  = var.enable_flow_logs
  cloudtrail_enabled     = var.enable_cloudtrail
  flow_logs_retention_days = var.flow_logs_retention_days
}

# ------------------------------------------------------------------------------
# Optional: Secrets Manager for external LLM and channel tokens
# ------------------------------------------------------------------------------
module "secrets" {
  source = "./modules/secrets"

  count = var.use_external_llm ? 1 : 0

  environment = var.environment
}

# ------------------------------------------------------------------------------
# OpenClaw: EC2, IAM, security group, user data
# ------------------------------------------------------------------------------
module "openclaw" {
  source = "./modules/openclaw"

  environment          = var.environment
  aws_region           = var.aws_region
  instance_type        = var.instance_type
  root_volume_size_gb  = var.root_volume_size_gb
  use_bedrock          = var.use_bedrock
  use_external_llm     = var.use_external_llm
  bedrock_model_id    = var.bedrock_model_id
  allowed_ssh_cidr     = var.allowed_ssh_cidr

  subnet_id  = var.use_private_subnet ? module.vpc.private_subnet_ids[0] : module.vpc.public_subnet_ids[0]
  vpc_id     = module.vpc.vpc_id
  vpc_cidr   = module.vpc.vpc_cidr

  create_vpc_endpoints = var.create_vpc_endpoints
  ssm_vpc_endpoint_id  = var.create_vpc_endpoints ? module.vpc.ssm_vpc_endpoint_id : null

  secrets_manager_secret_arn = var.use_external_llm ? module.secrets[0].secret_arn : null
}
