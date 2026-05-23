variable "aws_region" {
  description = "AWS region for resource deployment"
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Project name used for resource naming"
  type        = string
  default     = "lakehouse"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dev"
}

variable "alert_email" {
  description = "Email address for CloudWatch alert notifications"
  type        = string
  default     = ""
  sensitive   = true
}

variable "admin_arns" {
  description = "ARNs of IAM principals that should have admin access"
  type        = list(string)
  default     = []
}
