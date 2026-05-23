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

variable "lake_formation_admin_role_arn" {
  description = "ARN of the Lake Formation admin IAM role"
  type        = string
}

variable "glue_service_role_arn" {
  description = "ARN of the Glue service IAM role"
  type        = string
}

variable "athena_query_role_arn" {
  description = "ARN of the Athena query IAM role"
  type        = string
}

variable "raw_bucket_arn" {
  description = "ARN of the raw S3 bucket"
  type        = string
}

variable "curated_bucket_arn" {
  description = "ARN of the curated S3 bucket"
  type        = string
}

variable "raw_database_name" {
  description = "Name of the raw Glue catalog database"
  type        = string
}

variable "curated_database_name" {
  description = "Name of the curated Glue catalog database"
  type        = string
}
