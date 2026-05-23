output "bronze_to_silver_job_name" {
  description = "Name of the bronze-to-silver Glue job"
  value       = aws_glue_job.bronze_to_silver.name
}

output "silver_to_gold_job_name" {
  description = "Name of the silver-to-gold Glue job"
  value       = aws_glue_job.silver_to_gold.name
}

output "data_quality_check_job_name" {
  description = "Name of the data quality check Glue job"
  value       = aws_glue_job.data_quality_check.name
}

output "workflow_name" {
  description = "Name of the daily pipeline workflow"
  value       = aws_glue_workflow.daily_pipeline.name
}

output "workflow_arn" {
  description = "ARN of the daily pipeline workflow"
  value       = aws_glue_workflow.daily_pipeline.arn
}
