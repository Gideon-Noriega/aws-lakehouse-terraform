output "workgroup_name" {
  description = "Name of the Athena workgroup"
  value       = aws_athena_workgroup.primary.name
}

output "workgroup_id" {
  description = "ID of the Athena workgroup"
  value       = aws_athena_workgroup.primary.id
}

output "results_output_location" {
  description = "S3 location for Athena query results"
  value       = "s3://${var.artifacts_bucket_id}/athena-results/"
}
