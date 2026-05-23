output "lf_tag_sensitivity_key" {
  description = "Lake Formation tag key for data sensitivity"
  value       = aws_lakeformation_lf_tag.sensitivity.key
}

output "lf_tag_domain_key" {
  description = "Lake Formation tag key for data domain"
  value       = aws_lakeformation_lf_tag.domain.key
}

output "raw_data_location_arn" {
  description = "ARN of the registered raw data location"
  value       = aws_lakeformation_resource.raw.arn
}

output "curated_data_location_arn" {
  description = "ARN of the registered curated data location"
  value       = aws_lakeformation_resource.curated.arn
}
