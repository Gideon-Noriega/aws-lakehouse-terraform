output "raw_database_name" {
  description = "Name of the raw Glue catalog database"
  value       = aws_glue_catalog_database.raw.name
}

output "curated_database_name" {
  description = "Name of the curated Glue catalog database"
  value       = aws_glue_catalog_database.curated.name
}

output "raw_crawler_name" {
  description = "Name of the raw data crawler"
  value       = aws_glue_crawler.raw.name
}

output "curated_crawler_name" {
  description = "Name of the curated data crawler"
  value       = aws_glue_crawler.curated.name
}

output "vpc_connection_name" {
  description = "Name of the Glue VPC connection"
  value       = aws_glue_connection.vpc.name
}
