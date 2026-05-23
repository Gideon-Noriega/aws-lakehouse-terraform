output "kms_key_arn" {
  description = "ARN of the KMS key for lakehouse encryption"
  value       = aws_kms_key.lakehouse.arn
}

output "kms_key_id" {
  description = "ID of the KMS key for lakehouse encryption"
  value       = aws_kms_key.lakehouse.key_id
}

output "kms_key_alias" {
  description = "Alias of the KMS key"
  value       = aws_kms_alias.lakehouse.name
}

output "glue_service_role_arn" {
  description = "ARN of the Glue service IAM role"
  value       = aws_iam_role.glue_service_role.arn
}

output "glue_service_role_name" {
  description = "Name of the Glue service IAM role"
  value       = aws_iam_role.glue_service_role.name
}

output "firehose_delivery_role_arn" {
  description = "ARN of the Firehose delivery IAM role"
  value       = aws_iam_role.firehose_delivery_role.arn
}

output "firehose_delivery_role_name" {
  description = "Name of the Firehose delivery IAM role"
  value       = aws_iam_role.firehose_delivery_role.name
}

output "athena_query_role_arn" {
  description = "ARN of the Athena query IAM role"
  value       = aws_iam_role.athena_query_role.arn
}

output "athena_query_role_name" {
  description = "Name of the Athena query IAM role"
  value       = aws_iam_role.athena_query_role.name
}

output "lake_formation_admin_role_arn" {
  description = "ARN of the Lake Formation admin IAM role"
  value       = aws_iam_role.lake_formation_admin.arn
}

output "lake_formation_admin_role_name" {
  description = "Name of the Lake Formation admin IAM role"
  value       = aws_iam_role.lake_formation_admin.name
}
