################################################################################
# Glue Job: Bronze to Silver
################################################################################

resource "aws_glue_job" "bronze_to_silver" {
  name     = "${var.project}-${var.environment}-bronze-to-silver"
  role_arn = var.glue_service_role_arn

  command {
    name            = "glueetl"
    script_location = "${var.glue_scripts_path}/bronze_to_silver.py"
    python_version  = "3"
  }

  glue_version      = var.glue_version
  worker_type       = var.worker_type
  number_of_workers = var.number_of_workers
  timeout           = var.job_timeout_minutes

  default_arguments = {
    "--job-language"                     = "python"
    "--job-bookmark-option"              = "job-bookmark-enable"
    "--TempDir"                          = "s3://${var.artifacts_bucket_id}/temp/bronze-to-silver/"
    "--enable-metrics"                   = "true"
    "--enable-continuous-cloudwatch-log" = "true"
    "--enable-spark-ui"                  = "true"
    "--spark-event-logs-path"            = "s3://${var.artifacts_bucket_id}/spark-logs/bronze-to-silver/"
    "--source_database"                  = var.raw_database_name
    "--target_database"                  = var.curated_database_name
    "--source_bucket"                    = var.raw_bucket_id
    "--target_bucket"                    = var.curated_bucket_id
  }

  execution_property {
    max_concurrent_runs = 1
  }

  tags = merge(var.tags, {
    Name  = "${var.project}-${var.environment}-bronze-to-silver"
    Stage = "silver"
  })
}

################################################################################
# Glue Job: Silver to Gold
################################################################################

resource "aws_glue_job" "silver_to_gold" {
  name     = "${var.project}-${var.environment}-silver-to-gold"
  role_arn = var.glue_service_role_arn

  command {
    name            = "glueetl"
    script_location = "${var.glue_scripts_path}/silver_to_gold.py"
    python_version  = "3"
  }

  glue_version      = var.glue_version
  worker_type       = var.worker_type
  number_of_workers = var.number_of_workers
  timeout           = var.job_timeout_minutes

  default_arguments = {
    "--job-language"                     = "python"
    "--job-bookmark-option"              = "job-bookmark-enable"
    "--TempDir"                          = "s3://${var.artifacts_bucket_id}/temp/silver-to-gold/"
    "--enable-metrics"                   = "true"
    "--enable-continuous-cloudwatch-log" = "true"
    "--enable-spark-ui"                  = "true"
    "--spark-event-logs-path"            = "s3://${var.artifacts_bucket_id}/spark-logs/silver-to-gold/"
    "--source_database"                  = var.curated_database_name
    "--target_database"                  = var.curated_database_name
    "--target_bucket"                    = var.curated_bucket_id
  }

  execution_property {
    max_concurrent_runs = 1
  }

  tags = merge(var.tags, {
    Name  = "${var.project}-${var.environment}-silver-to-gold"
    Stage = "gold"
  })
}

################################################################################
# Glue Job: Data Quality Check
################################################################################

resource "aws_glue_job" "data_quality_check" {
  name     = "${var.project}-${var.environment}-data-quality-check"
  role_arn = var.glue_service_role_arn

  command {
    name            = "pythonshell"
    script_location = "${var.glue_scripts_path}/data_quality_check.py"
    python_version  = "3.9"
  }

  max_capacity = 0.0625
  timeout      = 15

  default_arguments = {
    "--job-language"    = "python"
    "--source_database" = var.curated_database_name
    "--target_bucket"   = var.curated_bucket_id
    "--environment"     = var.environment
    "library-set"       = "analytics"
  }

  execution_property {
    max_concurrent_runs = 1
  }

  tags = merge(var.tags, {
    Name  = "${var.project}-${var.environment}-data-quality-check"
    Stage = "quality"
  })
}

################################################################################
# Glue Workflow: Daily Pipeline
################################################################################

resource "aws_glue_workflow" "daily_pipeline" {
  name        = "${var.project}-${var.environment}-daily-pipeline"
  description = "Daily ETL pipeline: Bronze -> Silver -> Gold -> Quality Check"

  default_run_properties = {
    environment = var.environment
    project     = var.project
  }

  tags = merge(var.tags, {
    Name = "${var.project}-${var.environment}-daily-pipeline"
  })
}

# Scheduled trigger to start the workflow
resource "aws_glue_trigger" "daily_schedule" {
  name          = "${var.project}-${var.environment}-daily-schedule"
  type          = "SCHEDULED"
  schedule      = var.workflow_schedule
  workflow_name = aws_glue_workflow.daily_pipeline.name

  actions {
    job_name = aws_glue_job.bronze_to_silver.name
  }

  tags = merge(var.tags, {
    Name = "${var.project}-${var.environment}-daily-schedule"
  })
}

# Conditional trigger: bronze_to_silver SUCCESS -> silver_to_gold
resource "aws_glue_trigger" "silver_to_gold_trigger" {
  name          = "${var.project}-${var.environment}-silver-to-gold-trigger"
  type          = "CONDITIONAL"
  workflow_name = aws_glue_workflow.daily_pipeline.name

  predicate {
    conditions {
      job_name = aws_glue_job.bronze_to_silver.name
      state    = "SUCCEEDED"
    }
  }

  actions {
    job_name = aws_glue_job.silver_to_gold.name
  }

  tags = merge(var.tags, {
    Name = "${var.project}-${var.environment}-silver-to-gold-trigger"
  })
}

# Conditional trigger: silver_to_gold SUCCESS -> data_quality_check
resource "aws_glue_trigger" "data_quality_trigger" {
  name          = "${var.project}-${var.environment}-data-quality-trigger"
  type          = "CONDITIONAL"
  workflow_name = aws_glue_workflow.daily_pipeline.name

  predicate {
    conditions {
      job_name = aws_glue_job.silver_to_gold.name
      state    = "SUCCEEDED"
    }
  }

  actions {
    job_name = aws_glue_job.data_quality_check.name
  }

  tags = merge(var.tags, {
    Name = "${var.project}-${var.environment}-data-quality-trigger"
  })
}
