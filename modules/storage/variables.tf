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

variable "kms_key_arn" {
  description = "ARN of the KMS key for S3 encryption"
  type        = string
}

variable "raw_bucket_lifecycle_ia_days" {
  description = "Days before transitioning raw data to Infrequent Access"
  type        = number
  default     = 90
}

variable "raw_bucket_lifecycle_expire_days" {
  description = "Days before expiring raw data"
  type        = number
  default     = 365
}

variable "enable_versioning" {
  description = "Enable versioning on curated bucket"
  type        = bool
  default     = true
}

variable "enable_access_logging" {
  description = "Enable S3 access logging"
  type        = bool
  default     = true
}

variable "force_destroy" {
  description = "Allow bucket deletion even with objects (use for dev only)"
  type        = bool
  default     = false
}
