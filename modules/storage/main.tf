################################################################################
# S3 Bucket: Raw (Bronze Layer)
################################################################################

resource "aws_s3_bucket" "raw" {
  bucket        = "${var.project}-${var.environment}-raw"
  force_destroy = var.force_destroy

  tags = merge(var.tags, {
    Name  = "${var.project}-${var.environment}-raw"
    Layer = "bronze"
  })
}

resource "aws_s3_bucket_versioning" "raw" {
  bucket = aws_s3_bucket.raw.id

  versioning_configuration {
    status = "Suspended"
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "raw" {
  bucket = aws_s3_bucket.raw.id

  rule {
    id     = "transition-to-ia"
    status = "Enabled"

    transition {
      days          = var.raw_bucket_lifecycle_ia_days
      storage_class = "STANDARD_IA"
    }

    expiration {
      days = var.raw_bucket_lifecycle_expire_days
    }

    noncurrent_version_expiration {
      noncurrent_days = 30
    }
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "raw" {
  bucket = aws_s3_bucket.raw.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = var.kms_key_arn
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "raw" {
  bucket = aws_s3_bucket.raw.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

################################################################################
# S3 Bucket: Curated (Gold Layer)
################################################################################

resource "aws_s3_bucket" "curated" {
  bucket        = "${var.project}-${var.environment}-curated"
  force_destroy = var.force_destroy

  tags = merge(var.tags, {
    Name  = "${var.project}-${var.environment}-curated"
    Layer = "gold"
  })
}

resource "aws_s3_bucket_versioning" "curated" {
  bucket = aws_s3_bucket.curated.id

  versioning_configuration {
    status = var.enable_versioning ? "Enabled" : "Suspended"
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "curated" {
  bucket = aws_s3_bucket.curated.id

  rule {
    id     = "cleanup-old-versions"
    status = "Enabled"

    noncurrent_version_expiration {
      noncurrent_days = 90
    }

    noncurrent_version_transition {
      noncurrent_days = 30
      storage_class   = "STANDARD_IA"
    }
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "curated" {
  bucket = aws_s3_bucket.curated.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = var.kms_key_arn
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "curated" {
  bucket = aws_s3_bucket.curated.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

################################################################################
# S3 Bucket: Artifacts (Scripts, Athena Results, Logs)
################################################################################

resource "aws_s3_bucket" "artifacts" {
  bucket        = "${var.project}-${var.environment}-artifacts"
  force_destroy = var.force_destroy

  tags = merge(var.tags, {
    Name  = "${var.project}-${var.environment}-artifacts"
    Layer = "artifacts"
  })
}

resource "aws_s3_bucket_versioning" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id

  versioning_configuration {
    status = "Suspended"
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id

  rule {
    id     = "cleanup-athena-results"
    status = "Enabled"

    filter {
      prefix = "athena-results/"
    }

    expiration {
      days = 30
    }
  }

  rule {
    id     = "cleanup-temp"
    status = "Enabled"

    filter {
      prefix = "temp/"
    }

    expiration {
      days = 7
    }
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = var.kms_key_arn
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

################################################################################
# S3 Bucket: Access Logging
################################################################################

resource "aws_s3_bucket" "access_logs" {
  count = var.enable_access_logging ? 1 : 0

  bucket        = "${var.project}-${var.environment}-access-logs"
  force_destroy = var.force_destroy

  tags = merge(var.tags, {
    Name = "${var.project}-${var.environment}-access-logs"
  })
}

resource "aws_s3_bucket_public_access_block" "access_logs" {
  count = var.enable_access_logging ? 1 : 0

  bucket = aws_s3_bucket.access_logs[0].id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "access_logs" {
  count = var.enable_access_logging ? 1 : 0

  bucket = aws_s3_bucket.access_logs[0].id

  rule {
    id     = "expire-logs"
    status = "Enabled"

    expiration {
      days = 90
    }
  }
}

resource "aws_s3_bucket_logging" "raw" {
  count = var.enable_access_logging ? 1 : 0

  bucket        = aws_s3_bucket.raw.id
  target_bucket = aws_s3_bucket.access_logs[0].id
  target_prefix = "raw/"
}

resource "aws_s3_bucket_logging" "curated" {
  count = var.enable_access_logging ? 1 : 0

  bucket        = aws_s3_bucket.curated.id
  target_bucket = aws_s3_bucket.access_logs[0].id
  target_prefix = "curated/"
}

################################################################################
# Upload Glue Scripts to Artifacts Bucket
################################################################################

resource "aws_s3_object" "glue_scripts" {
  for_each = fileset("${path.root}/../../glue_scripts", "*.py")

  bucket = aws_s3_bucket.artifacts.id
  key    = "glue-scripts/${each.value}"
  source = "${path.root}/../../glue_scripts/${each.value}"
  etag   = filemd5("${path.root}/../../glue_scripts/${each.value}")

  tags = merge(var.tags, {
    Name = each.value
  })
}
