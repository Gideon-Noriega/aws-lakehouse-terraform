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

variable "glue_service_role_arn" {
  description = "ARN of the Glue service IAM role"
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

variable "glue_scripts_path" {
  description = "S3 path for Glue ETL scripts"
  type        = string
}

variable "artifacts_bucket_id" {
  description = "ID of the artifacts S3 bucket for temp storage"
  type        = string
}

variable "raw_bucket_id" {
  description = "ID of the raw S3 bucket"
  type        = string
}

variable "curated_bucket_id" {
  description = "ID of the curated S3 bucket"
  type        = string
}

variable "vpc_connection_name" {
  description = "Name of the Glue VPC connection"
  type        = string
  default     = ""
}

variable "glue_version" {
  description = "Glue version to use for ETL jobs"
  type        = string
  default     = "4.0"
}

variable "worker_type" {
  description = "Worker type for Glue jobs (Standard, G.1X, G.2X)"
  type        = string
  default     = "G.1X"

  validation {
    condition     = contains(["Standard", "G.1X", "G.2X", "G.025X", "G.4X", "G.8X"], var.worker_type)
    error_message = "Worker type must be one of: Standard, G.1X, G.2X, G.025X, G.4X, G.8X."
  }
}

variable "number_of_workers" {
  description = "Number of workers for Glue jobs"
  type        = number
  default     = 2
}

variable "job_timeout_minutes" {
  description = "Timeout in minutes for Glue ETL jobs"
  type        = number
  default     = 30
}

variable "workflow_schedule" {
  description = "Cron schedule for the daily pipeline workflow"
  type        = string
  default     = "cron(0 2 * * ? *)"
}
