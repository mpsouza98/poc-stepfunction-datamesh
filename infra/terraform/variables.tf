variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Deployment environment (e.g., dev, qa, prod)"
  type        = string
  default     = "dev"
}

variable "project_prefix" {
  description = "Project prefix for naming"
  type        = string
  default     = "poc-data-mesh"
}

variable "aws_profile" {
  description = "AWS named profile (SSO)"
  type        = string
  default     = "mpsouza"
}

variable "notification_email" {
  description = "Email to subscribe to SPEC partition alert SNS (optional)."
  type        = string
  default     = ""
}

variable "enable_sns_email_subscription" {
  description = "Whether to create email subscription to SNS alerts"
  type        = bool
  default     = false
}

locals {
  name_base = replace(lower(var.project_prefix), "_", "-")
  tags = {
    Project     = var.project_prefix
    Environment = var.environment
    Owner       = var.aws_profile
    ManagedBy   = "Terraform"
  }
}
