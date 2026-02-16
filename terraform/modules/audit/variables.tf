variable "environment" {
  description = "Environment name"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID for Flow Logs"
  type        = string
}

variable "vpc_flow_logs_enabled" {
  description = "Enable VPC Flow Logs"
  type        = bool
  default     = true
}

variable "cloudtrail_enabled" {
  description = "Enable CloudTrail"
  type        = bool
  default     = true
}

variable "flow_logs_retention_days" {
  description = "CloudWatch Logs retention for VPC Flow Logs (days)"
  type        = number
  default     = 7
}
