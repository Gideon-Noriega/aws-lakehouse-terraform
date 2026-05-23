################################################################################
# Glue Catalog Databases
################################################################################

resource "aws_glue_catalog_database" "raw" {
  name        = "${replace(var.project, "-", "_")}_${var.environment}_raw_db"
  description = "Raw (Bronze) layer database for ${var.project} ${var.environment}"

  create_table_default_permission {
    permissions = ["ALL"]

    principal {
      data_lake_principal_identifier = "IAM_ALLOWED_PRINCIPALS"
    }
  }
}

resource "aws_glue_catalog_database" "curated" {
  name        = "${replace(var.project, "-", "_")}_${var.environment}_curated_db"
  description = "Curated (Gold) layer database for ${var.project} ${var.environment}"

  create_table_default_permission {
    permissions = ["ALL"]

    principal {
      data_lake_principal_identifier = "IAM_ALLOWED_PRINCIPALS"
    }
  }
}

################################################################################
# Glue Connection (VPC)
################################################################################

resource "aws_glue_connection" "vpc" {
  name            = "${var.project}-${var.environment}-vpc-connection"
  connection_type = "NETWORK"

  physical_connection_requirements {
    availability_zone      = data.aws_subnet.selected.availability_zone
    security_group_id_list = [var.glue_connection_sg_id]
    subnet_id              = var.subnet_id
  }

  tags = var.tags
}

data "aws_subnet" "selected" {
  id = var.subnet_id
}

################################################################################
# Glue Classifiers
################################################################################

resource "aws_glue_classifier" "json" {
  name = "${var.project}-${var.environment}-json-classifier"

  json_classifier {
    json_path = "$[*]"
  }
}

resource "aws_glue_classifier" "csv" {
  name = "${var.project}-${var.environment}-csv-classifier"

  csv_classifier {
    allow_single_column    = false
    contains_header        = "PRESENT"
    delimiter              = ","
    disable_value_trimming = false
    quote_symbol           = "\""
  }
}

################################################################################
# Glue Crawlers
################################################################################

resource "aws_glue_crawler" "raw" {
  name          = "${var.project}-${var.environment}-raw-crawler"
  role          = var.glue_service_role_arn
  database_name = aws_glue_catalog_database.raw.name

  s3_target {
    path = "s3://${var.raw_bucket_id}/"
  }

  schema_change_policy {
    delete_behavior = "LOG"
    update_behavior = "UPDATE_IN_DATABASE"
  }

  configuration = jsonencode({
    Version = 1.0
    Grouping = {
      TableGroupingPolicy = "CombineCompatibleSchemas"
    }
    CrawlerOutput = {
      Partitions = {
        AddOrUpdateBehavior = "InheritFromTable"
      }
    }
  })

  schedule = var.crawler_schedule != "" ? var.crawler_schedule : null

  tags = merge(var.tags, {
    Name = "${var.project}-${var.environment}-raw-crawler"
  })
}

resource "aws_glue_crawler" "curated" {
  name          = "${var.project}-${var.environment}-curated-crawler"
  role          = var.glue_service_role_arn
  database_name = aws_glue_catalog_database.curated.name

  s3_target {
    path = "s3://${var.curated_bucket_id}/"
  }

  schema_change_policy {
    delete_behavior = "LOG"
    update_behavior = "UPDATE_IN_DATABASE"
  }

  configuration = jsonencode({
    Version = 1.0
    Grouping = {
      TableGroupingPolicy = "CombineCompatibleSchemas"
    }
    CrawlerOutput = {
      Partitions = {
        AddOrUpdateBehavior = "InheritFromTable"
      }
    }
  })

  schedule = var.crawler_schedule != "" ? var.crawler_schedule : null

  tags = merge(var.tags, {
    Name = "${var.project}-${var.environment}-curated-crawler"
  })
}
