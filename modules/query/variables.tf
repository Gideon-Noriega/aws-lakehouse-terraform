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

variable "artifacts_bucket_id" {
  description = "ID of the artifacts S3 bucket for query results"
  type        = string
}

variable "kms_key_arn" {
  description = "ARN of the KMS key for encryption"
  type        = string
}

variable "curated_database_name" {
  description = "Name of the curated Glue catalog database"
  type        = string
}

variable "bytes_scanned_cutoff_per_query" {
  description = "Maximum bytes scanned per query (cost control)"
  type        = number
  default     = 104857600 # 100MB for dev

  validation {
    condition     = var.bytes_scanned_cutoff_per_query > 0
    error_message = "Bytes scanned cutoff must be a positive number."
  }
}

variable "enforce_workgroup_configuration" {
  description = "Whether to enforce workgroup configuration on queries"
  type        = bool
  default     = true
}
