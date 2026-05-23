output "raw_bucket_id" {
  description = "ID of the raw (bronze) S3 bucket"
  value       = aws_s3_bucket.raw.id
}

output "raw_bucket_arn" {
  description = "ARN of the raw (bronze) S3 bucket"
  value       = aws_s3_bucket.raw.arn
}

output "curated_bucket_id" {
  description = "ID of the curated (gold) S3 bucket"
  value       = aws_s3_bucket.curated.id
}

output "curated_bucket_arn" {
  description = "ARN of the curated (gold) S3 bucket"
  value       = aws_s3_bucket.curated.arn
}

output "artifacts_bucket_id" {
  description = "ID of the artifacts S3 bucket"
  value       = aws_s3_bucket.artifacts.id
}

output "artifacts_bucket_arn" {
  description = "ARN of the artifacts S3 bucket"
  value       = aws_s3_bucket.artifacts.arn
}

output "access_logs_bucket_id" {
  description = "ID of the access logs S3 bucket"
  value       = var.enable_access_logging ? aws_s3_bucket.access_logs[0].id : null
}

output "glue_scripts_path" {
  description = "S3 path prefix for Glue scripts"
  value       = "s3://${aws_s3_bucket.artifacts.id}/glue-scripts"
}
