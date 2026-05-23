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

variable "firehose_delivery_stream_name" {
  description = "Name of the Firehose delivery stream to monitor"
  type        = string
}

variable "glue_job_names" {
  description = "List of Glue job names to monitor"
  type        = list(string)
}

variable "raw_bucket_id" {
  description = "ID of the raw S3 bucket to monitor"
  type        = string
}

variable "curated_bucket_id" {
  description = "ID of the curated S3 bucket to monitor"
  type        = string
}

variable "alert_email" {
  description = "Email address for alert notifications"
  type        = string
  default     = ""
  sensitive   = true
}

variable "enable_dashboard" {
  description = "Whether to create the CloudWatch dashboard"
  type        = bool
  default     = true
}

variable "alarm_evaluation_periods" {
  description = "Number of periods for alarm evaluation"
  type        = number
  default     = 1
}

variable "s3_bucket_size_threshold_gb" {
  description = "S3 bucket size threshold in GB for alarm"
  type        = number
  default     = 100
}
