################################################################################
# Lake Formation Settings
################################################################################

data "aws_caller_identity" "current" {}

resource "aws_lakeformation_data_lake_settings" "main" {
  admins = [var.lake_formation_admin_role_arn]

  create_database_default_permissions {
    permissions = ["ALL"]
    principal   = var.lake_formation_admin_role_arn
  }

  create_table_default_permissions {
    permissions = ["ALL"]
    principal   = var.lake_formation_admin_role_arn
  }
}

################################################################################
# Register S3 Data Locations
################################################################################

resource "aws_lakeformation_resource" "raw" {
  arn      = var.raw_bucket_arn
  role_arn = var.lake_formation_admin_role_arn
}

resource "aws_lakeformation_resource" "curated" {
  arn      = var.curated_bucket_arn
  role_arn = var.lake_formation_admin_role_arn
}

################################################################################
# Database Permissions: Data Engineers (Glue Role) - Full Access
################################################################################

resource "aws_lakeformation_permissions" "glue_raw_database" {
  principal   = var.glue_service_role_arn
  permissions = ["ALL", "CREATE_TABLE", "ALTER", "DROP", "DESCRIBE"]

  database {
    name = var.raw_database_name
  }
}

resource "aws_lakeformation_permissions" "glue_curated_database" {
  principal   = var.glue_service_role_arn
  permissions = ["ALL", "CREATE_TABLE", "ALTER", "DROP", "DESCRIBE"]

  database {
    name = var.curated_database_name
  }
}

resource "aws_lakeformation_permissions" "glue_raw_tables" {
  principal   = var.glue_service_role_arn
  permissions = ["ALL", "SELECT", "INSERT", "DELETE", "DESCRIBE", "ALTER"]

  table {
    database_name = var.raw_database_name
    wildcard      = true
  }
}

resource "aws_lakeformation_permissions" "glue_curated_tables" {
  principal   = var.glue_service_role_arn
  permissions = ["ALL", "SELECT", "INSERT", "DELETE", "DESCRIBE", "ALTER"]

  table {
    database_name = var.curated_database_name
    wildcard      = true
  }
}

################################################################################
# Database Permissions: Analysts (Athena Role) - Read Only
################################################################################

resource "aws_lakeformation_permissions" "athena_curated_database" {
  principal   = var.athena_query_role_arn
  permissions = ["DESCRIBE"]

  database {
    name = var.curated_database_name
  }
}

resource "aws_lakeformation_permissions" "athena_curated_tables" {
  principal   = var.athena_query_role_arn
  permissions = ["SELECT", "DESCRIBE"]

  table {
    database_name = var.curated_database_name
    wildcard      = true
  }
}

################################################################################
# Tag-Based Access Control (LF-Tags)
################################################################################

resource "aws_lakeformation_lf_tag" "sensitivity" {
  key    = "sensitivity"
  values = ["public", "internal", "restricted"]
}

resource "aws_lakeformation_lf_tag" "domain" {
  key    = "domain"
  values = ["events", "users", "transactions", "metrics"]
}

# Grant Glue role access to all sensitivity levels
resource "aws_lakeformation_permissions" "glue_all_sensitivity" {
  principal   = var.glue_service_role_arn
  permissions = ["ALL", "SELECT", "INSERT", "DELETE", "DESCRIBE", "ALTER"]

  lf_tag_policy {
    resource_type = "TABLE"

    expression {
      key    = "sensitivity"
      values = ["public", "internal", "restricted"]
    }
  }
}

# Grant Athena role access to public and internal only (not restricted/PII)
resource "aws_lakeformation_permissions" "athena_limited_sensitivity" {
  principal   = var.athena_query_role_arn
  permissions = ["SELECT", "DESCRIBE"]

  lf_tag_policy {
    resource_type = "TABLE"

    expression {
      key    = "sensitivity"
      values = ["public", "internal"]
    }
  }
}
