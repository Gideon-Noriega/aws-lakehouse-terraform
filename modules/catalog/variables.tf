variable "project" {
  description = "Project name used for resource naming"
  type        = string
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
}

variable "tags" {
  description = "Common tags to apply to all resources"
  type        = map(string)
  default     = {}
}

variable "raw_bucket_id" {
  description = "ID of the raw S3 bucket"
  type        = string
}

variable "curated_bucket_id" {
  description = "ID of the curated S3 bucket"
  type        = string
}

variable "glue_service_role_arn" {
  description = "ARN of the Glue service IAM role"
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC for Glue connection"
  type        = string
}

variable "subnet_id" {
  description = "ID of the subnet for Glue connection"
  type        = string
}

variable "glue_connection_sg_id" {
  description = "Security group ID for Glue connections"
  type        = string
}

variable "crawler_schedule" {
  description = "Cron schedule for Glue crawlers (empty string to disable)"
  type        = string
  default     = "cron(0 6 * * ? *)"
}
