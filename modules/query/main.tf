################################################################################
# Athena Workgroup
################################################################################

resource "aws_athena_workgroup" "primary" {
  name        = "${var.project}-${var.environment}-workgroup"
  description = "Primary workgroup for ${var.project} ${var.environment} analytics"
  state       = "ENABLED"

  configuration {
    enforce_workgroup_configuration    = var.enforce_workgroup_configuration
    publish_cloudwatch_metrics_enabled = true
    bytes_scanned_cutoff_per_query     = var.bytes_scanned_cutoff_per_query

    result_configuration {
      output_location = "s3://${var.artifacts_bucket_id}/athena-results/"

      encryption_configuration {
        encryption_option = "SSE_KMS"
        kms_key_arn       = var.kms_key_arn
      }
    }

    engine_version {
      selected_engine_version = "Athena engine version 3"
    }
  }

  tags = merge(var.tags, {
    Name = "${var.project}-${var.environment}-workgroup"
  })
}

################################################################################
# Named Queries
################################################################################

resource "aws_athena_named_query" "table_row_counts" {
  name        = "${var.project}-${var.environment}-table-row-counts"
  workgroup   = aws_athena_workgroup.primary.id
  database    = var.curated_database_name
  description = "Get row counts for all tables in the curated database"

  query = <<-SQL
    SELECT
      table_name,
      row_count
    FROM information_schema.tables
    WHERE table_schema = '${var.curated_database_name}'
    ORDER BY table_name;
  SQL
}

resource "aws_athena_named_query" "recent_data_check" {
  name        = "${var.project}-${var.environment}-recent-data-check"
  workgroup   = aws_athena_workgroup.primary.id
  database    = var.curated_database_name
  description = "Check for data freshness - verify recent partitions exist"

  query = <<-SQL
    SELECT
      '$path' as partition_path,
      COUNT(*) as record_count
    FROM "${var.curated_database_name}"."events"
    WHERE year = CAST(YEAR(current_date) AS VARCHAR)
      AND month = LPAD(CAST(MONTH(current_date) AS VARCHAR), 2, '0')
      AND day = LPAD(CAST(DAY(current_date) AS VARCHAR), 2, '0')
    GROUP BY '$path'
    ORDER BY partition_path;
  SQL
}

resource "aws_athena_named_query" "storage_analysis" {
  name        = "${var.project}-${var.environment}-storage-analysis"
  workgroup   = aws_athena_workgroup.primary.id
  database    = var.curated_database_name
  description = "Analyze storage patterns and partition sizes"

  query = <<-SQL
    SELECT
      year,
      month,
      COUNT(*) as record_count,
      SUM(CAST(LENGTH(CAST(ROW(*) AS VARCHAR)) AS BIGINT)) as approx_size_bytes
    FROM "${var.curated_database_name}"."events"
    GROUP BY year, month
    ORDER BY year DESC, month DESC
    LIMIT 12;
  SQL
}
