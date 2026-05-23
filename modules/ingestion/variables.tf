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

variable "raw_bucket_arn" {
  description = "ARN of the raw S3 bucket"
  type        = string
}

variable "raw_bucket_id" {
  description = "ID of the raw S3 bucket"
  type        = string
}

variable "firehose_delivery_role_arn" {
  description = "ARN of the Firehose delivery IAM role"
  type        = string
}

variable "kms_key_arn" {
  description = "ARN of the KMS key for encryption"
  type        = string
}

variable "buffer_size_mb" {
  description = "Firehose buffer size in MB (1-128)"
  type        = number
  default     = 5

  validation {
    condition     = var.buffer_size_mb >= 1 && var.buffer_size_mb <= 128
    error_message = "Buffer size must be between 1 and 128 MB."
  }
}

variable "buffer_interval_seconds" {
  description = "Firehose buffer interval in seconds (60-900)"
  type        = number
  default     = 300

  validation {
    condition     = var.buffer_interval_seconds >= 60 && var.buffer_interval_seconds <= 900
    error_message = "Buffer interval must be between 60 and 900 seconds."
  }
}
