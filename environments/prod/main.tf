################################################################################
# Terraform Configuration
################################################################################

terraform {
  required_version = "~> 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = local.common_tags
  }
}

################################################################################
# Local Values
################################################################################

locals {
  common_tags = {
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "terraform"
    Owner       = "data-engineering"
  }
}

################################################################################
# Module: Security (IAM + KMS)
################################################################################

module "security" {
  source = "../../modules/security"

  project     = var.project
  environment = var.environment
  tags        = local.common_tags

  kms_key_deletion_window = 30 # Maximum protection for prod
  enable_key_rotation     = true
  admin_arns              = var.admin_arns
}

################################################################################
# Module: Networking (VPC + Endpoints)
################################################################################

module "networking" {
  source = "../../modules/networking"

  project     = var.project
  environment = var.environment
  tags        = local.common_tags

  vpc_cidr             = "10.1.0.0/16"
  availability_zones   = ["${var.aws_region}a", "${var.aws_region}b"]
  private_subnet_cidrs = ["10.1.1.0/24", "10.1.2.0/24"]
  public_subnet_cidrs  = ["10.1.101.0/24", "10.1.102.0/24"]
  enable_nat_gateway   = true
  single_nat_gateway   = false # HA: one NAT per AZ in prod
}

################################################################################
# Module: Storage (S3 Buckets)
################################################################################

module "storage" {
  source = "../../modules/storage"

  project     = var.project
  environment = var.environment
  tags        = local.common_tags

  kms_key_arn                      = module.security.kms_key_arn
  raw_bucket_lifecycle_ia_days     = 90
  raw_bucket_lifecycle_expire_days = 730 # 2 years retention in prod
  enable_versioning                = true
  enable_access_logging            = true
  force_destroy                    = false # Protect prod data
}

################################################################################
# Module: Catalog (Glue Data Catalog)
################################################################################

module "catalog" {
  source = "../../modules/catalog"

  project     = var.project
  environment = var.environment
  tags        = local.common_tags

  raw_bucket_id         = module.storage.raw_bucket_id
  curated_bucket_id     = module.storage.curated_bucket_id
  glue_service_role_arn = module.security.glue_service_role_arn
  vpc_id                = module.networking.vpc_id
  subnet_id             = module.networking.private_subnet_ids[0]
  glue_connection_sg_id = module.networking.glue_connection_sg_id
  crawler_schedule      = "cron(0 6 * * ? *)"
}

################################################################################
# Module: Ingestion (Kinesis Firehose)
################################################################################

module "ingestion" {
  source = "../../modules/ingestion"

  project     = var.project
  environment = var.environment
  tags        = local.common_tags

  raw_bucket_arn            = module.storage.raw_bucket_arn
  raw_bucket_id             = module.storage.raw_bucket_id
  firehose_delivery_role_arn = module.security.firehose_delivery_role_arn
  kms_key_arn               = module.security.kms_key_arn
  buffer_size_mb            = 64  # Larger buffer for prod throughput
  buffer_interval_seconds   = 60  # More frequent delivery
}

################################################################################
# Module: Processing (Glue ETL Jobs)
################################################################################

module "processing" {
  source = "../../modules/processing"

  project     = var.project
  environment = var.environment
  tags        = local.common_tags

  glue_service_role_arn = module.security.glue_service_role_arn
  raw_database_name     = module.catalog.raw_database_name
  curated_database_name = module.catalog.curated_database_name
  glue_scripts_path     = module.storage.glue_scripts_path
  artifacts_bucket_id   = module.storage.artifacts_bucket_id
  raw_bucket_id         = module.storage.raw_bucket_id
  curated_bucket_id     = module.storage.curated_bucket_id
  vpc_connection_name   = module.catalog.vpc_connection_name

  glue_version        = "4.0"
  worker_type         = "G.2X"  # More powerful workers for prod
  number_of_workers   = 5       # More workers for prod volume
  job_timeout_minutes = 60      # Longer timeout for prod
  workflow_schedule   = "cron(0 2 * * ? *)"
}

################################################################################
# Module: Query (Athena)
################################################################################

module "query" {
  source = "../../modules/query"

  project     = var.project
  environment = var.environment
  tags        = local.common_tags

  artifacts_bucket_id            = module.storage.artifacts_bucket_id
  kms_key_arn                    = module.security.kms_key_arn
  curated_database_name          = module.catalog.curated_database_name
  bytes_scanned_cutoff_per_query = 10737418240 # 10GB limit for prod
  enforce_workgroup_configuration = true
}

################################################################################
# Module: Governance (Lake Formation)
################################################################################

module "governance" {
  source = "../../modules/governance"

  project     = var.project
  environment = var.environment
  tags        = local.common_tags

  lake_formation_admin_role_arn = module.security.lake_formation_admin_role_arn
  glue_service_role_arn        = module.security.glue_service_role_arn
  athena_query_role_arn        = module.security.athena_query_role_arn
  raw_bucket_arn               = module.storage.raw_bucket_arn
  curated_bucket_arn           = module.storage.curated_bucket_arn
  raw_database_name            = module.catalog.raw_database_name
  curated_database_name        = module.catalog.curated_database_name
}

################################################################################
# Module: Monitoring (CloudWatch + SNS)
################################################################################

module "monitoring" {
  source = "../../modules/monitoring"

  project     = var.project
  environment = var.environment
  tags        = local.common_tags

  firehose_delivery_stream_name = module.ingestion.firehose_delivery_stream_name
  glue_job_names = [
    module.processing.bronze_to_silver_job_name,
    module.processing.silver_to_gold_job_name,
    module.processing.data_quality_check_job_name,
  ]
  raw_bucket_id               = module.storage.raw_bucket_id
  curated_bucket_id           = module.storage.curated_bucket_id
  alert_email                 = var.alert_email
  enable_dashboard            = true
  s3_bucket_size_threshold_gb = 500 # Higher threshold for prod
}
