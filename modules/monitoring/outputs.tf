output "sns_topic_arn" {
  description = "ARN of the SNS alerts topic"
  value       = aws_sns_topic.alerts.arn
}

output "sns_topic_name" {
  description = "Name of the SNS alerts topic"
  value       = aws_sns_topic.alerts.name
}

output "dashboard_name" {
  description = "Name of the CloudWatch dashboard"
  value       = var.enable_dashboard ? aws_cloudwatch_dashboard.lakehouse[0].dashboard_name : null
}

output "glue_failure_alarm_arns" {
  description = "ARNs of the Glue job failure alarms"
  value       = { for k, v in aws_cloudwatch_metric_alarm.glue_job_failure : k => v.arn }
}
