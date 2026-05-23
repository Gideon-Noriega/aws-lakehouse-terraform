################################################################################
# Networking Outputs
################################################################################

output "vpc_id" {
  description = "ID of the VPC"
  value       = module.networking.vpc_id
}

output "private_subnet_ids" {
  description = "IDs of private subnets"
  value       = module.networking.private_subnet_ids
}

################################################################################
# Storage Outputs
################################################################################

output "raw_bucket_id" {
  description = "ID of the raw (bronze) S3 bucket"
  value       = module.storage.raw_bucket_id
}

output "curated_bucket_id" {
  description = "ID of the curated (gold) S3 bucket"
  value       = module.storage.curated_bucket_id
}

output "artifacts_bucket_id" {
  description = "ID of the artifacts S3 bucket"
  value       = module.storage.artifacts_bucket_id
}

################################################################################
# Catalog Outputs
################################################################################

output "raw_database_name" {
  description = "Name of the raw Glue catalog database"
  value       = module.catalog.raw_database_name
}

output "curated_database_name" {
  description = "Name of the curated Glue catalog database"
  value       = module.catalog.curated_database_name
}

################################################################################
# Ingestion Outputs
################################################################################

output "firehose_delivery_stream_name" {
  description = "Name of the Firehose delivery stream"
  value       = module.ingestion.firehose_delivery_stream_name
}

################################################################################
# Processing Outputs
################################################################################

output "glue_workflow_name" {
  description = "Name of the daily pipeline workflow"
  value       = module.processing.workflow_name
}

################################################################################
# Query Outputs
################################################################################

output "athena_workgroup_name" {
  description = "Name of the Athena workgroup"
  value       = module.query.workgroup_name
}

################################################################################
# Security Outputs
################################################################################

output "kms_key_arn" {
  description = "ARN of the KMS encryption key"
  value       = module.security.kms_key_arn
  sensitive   = true
}

################################################################################
# Monitoring Outputs
################################################################################

output "sns_alerts_topic_arn" {
  description = "ARN of the SNS alerts topic"
  value       = module.monitoring.sns_topic_arn
}

output "dashboard_name" {
  description = "Name of the CloudWatch dashboard"
  value       = module.monitoring.dashboard_name
}
