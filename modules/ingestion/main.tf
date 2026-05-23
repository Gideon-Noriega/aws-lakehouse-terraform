################################################################################
# CloudWatch Log Group for Firehose
################################################################################

resource "aws_cloudwatch_log_group" "firehose" {
  name              = "/aws/kinesisfirehose/${var.project}-${var.environment}"
  retention_in_days = 14

  tags = merge(var.tags, {
    Name = "${var.project}-${var.environment}-firehose-logs"
  })
}

resource "aws_cloudwatch_log_stream" "firehose_s3" {
  name           = "S3Delivery"
  log_group_name = aws_cloudwatch_log_group.firehose.name
}

################################################################################
# Kinesis Firehose Delivery Stream
################################################################################

resource "aws_kinesis_firehose_delivery_stream" "lakehouse" {
  name        = "${var.project}-${var.environment}-delivery-stream"
  destination = "extended_s3"

  extended_s3_configuration {
    role_arn   = var.firehose_delivery_role_arn
    bucket_arn = var.raw_bucket_arn

    # Buffer configuration
    buffering_size     = var.buffer_size_mb
    buffering_interval = var.buffer_interval_seconds

    # Compression
    compression_format = "GZIP"

    # Dynamic partitioning by date
    prefix              = "data/year=!{timestamp:yyyy}/month=!{timestamp:MM}/day=!{timestamp:dd}/hour=!{timestamp:HH}/"
    error_output_prefix = "errors/year=!{timestamp:yyyy}/month=!{timestamp:MM}/day=!{timestamp:dd}/hour=!{timestamp:HH}/!{firehose:error-output-type}/"

    # Encryption
    kms_key_arn = var.kms_key_arn

    # CloudWatch logging
    cloudwatch_logging_options {
      enabled         = true
      log_group_name  = aws_cloudwatch_log_group.firehose.name
      log_stream_name = aws_cloudwatch_log_stream.firehose_s3.name
    }

    # Processing configuration (format conversion)
    processing_configuration {
      enabled = true

      processors {
        type = "AppendDelimiterToRecord"
      }
    }
  }

  server_side_encryption {
    enabled  = true
    key_type = "CUSTOMER_MANAGED_CMK"
    key_arn  = var.kms_key_arn
  }

  tags = merge(var.tags, {
    Name = "${var.project}-${var.environment}-delivery-stream"
  })
}
