################################################################################
# SNS Topic for Alerts
################################################################################

resource "aws_sns_topic" "alerts" {
  name = "${var.project}-${var.environment}-lakehouse-alerts"

  tags = merge(var.tags, {
    Name = "${var.project}-${var.environment}-lakehouse-alerts"
  })
}

resource "aws_sns_topic_subscription" "email" {
  count = var.alert_email != "" ? 1 : 0

  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

################################################################################
# CloudWatch Alarms: Glue Job Failures
################################################################################

resource "aws_cloudwatch_metric_alarm" "glue_job_failure" {
  for_each = toset(var.glue_job_names)

  alarm_name          = "${var.project}-${var.environment}-glue-failure-${each.value}"
  alarm_description   = "Alert when Glue job ${each.value} fails"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = var.alarm_evaluation_periods
  metric_name         = "glue.driver.aggregate.numFailedTasks"
  namespace           = "Glue"
  period              = 300
  statistic           = "Sum"
  threshold           = 1
  treat_missing_data  = "notBreaching"

  dimensions = {
    JobName = each.value
    Type    = "gauge"
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]

  tags = merge(var.tags, {
    Name = "${var.project}-${var.environment}-glue-failure-${each.value}"
  })
}

################################################################################
# CloudWatch Alarms: Firehose Delivery Errors
################################################################################

resource "aws_cloudwatch_metric_alarm" "firehose_delivery_errors" {
  alarm_name          = "${var.project}-${var.environment}-firehose-delivery-errors"
  alarm_description   = "Alert when Firehose delivery stream has delivery failures"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = var.alarm_evaluation_periods
  metric_name         = "DeliveryToS3.DataFreshness"
  namespace           = "AWS/Firehose"
  period              = 300
  statistic           = "Maximum"
  threshold           = 900 # 15 minutes
  treat_missing_data  = "notBreaching"

  dimensions = {
    DeliveryStreamName = var.firehose_delivery_stream_name
  }

  alarm_actions = [aws_sns_topic.alerts.arn]

  tags = merge(var.tags, {
    Name = "${var.project}-${var.environment}-firehose-delivery-errors"
  })
}

################################################################################
# CloudWatch Alarms: S3 Bucket Size
################################################################################

resource "aws_cloudwatch_metric_alarm" "raw_bucket_size" {
  alarm_name          = "${var.project}-${var.environment}-raw-bucket-size"
  alarm_description   = "Alert when raw bucket exceeds ${var.s3_bucket_size_threshold_gb}GB"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "BucketSizeBytes"
  namespace           = "AWS/S3"
  period              = 86400 # Daily
  statistic           = "Average"
  threshold           = var.s3_bucket_size_threshold_gb * 1073741824 # Convert GB to bytes
  treat_missing_data  = "notBreaching"

  dimensions = {
    BucketName  = var.raw_bucket_id
    StorageType = "StandardStorage"
  }

  alarm_actions = [aws_sns_topic.alerts.arn]

  tags = merge(var.tags, {
    Name = "${var.project}-${var.environment}-raw-bucket-size"
  })
}

################################################################################
# CloudWatch Dashboard
################################################################################

resource "aws_cloudwatch_dashboard" "lakehouse" {
  count = var.enable_dashboard ? 1 : 0

  dashboard_name = "${var.project}-${var.environment}-lakehouse"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "text"
        x      = 0
        y      = 0
        width  = 24
        height = 1
        properties = {
          markdown = "# ${var.project} - ${var.environment} Lakehouse Dashboard"
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 1
        width  = 12
        height = 6
        properties = {
          title  = "Firehose - Incoming Records"
          region = data.aws_region.current.name
          metrics = [
            ["AWS/Firehose", "IncomingRecords", "DeliveryStreamName", var.firehose_delivery_stream_name, { stat = "Sum", period = 300 }]
          ]
          view = "timeSeries"
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 1
        width  = 12
        height = 6
        properties = {
          title  = "Firehose - Delivery to S3 (Success/Failure)"
          region = data.aws_region.current.name
          metrics = [
            ["AWS/Firehose", "DeliveryToS3.Success", "DeliveryStreamName", var.firehose_delivery_stream_name, { stat = "Sum", period = 300 }],
            ["AWS/Firehose", "DeliveryToS3.Records", "DeliveryStreamName", var.firehose_delivery_stream_name, { stat = "Sum", period = 300 }]
          ]
          view = "timeSeries"
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 7
        width  = 12
        height = 6
        properties = {
          title  = "S3 - Bucket Size (Bytes)"
          region = data.aws_region.current.name
          metrics = [
            ["AWS/S3", "BucketSizeBytes", "BucketName", var.raw_bucket_id, "StorageType", "StandardStorage", { stat = "Average", period = 86400 }],
            ["AWS/S3", "BucketSizeBytes", "BucketName", var.curated_bucket_id, "StorageType", "StandardStorage", { stat = "Average", period = 86400 }]
          ]
          view = "timeSeries"
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 7
        width  = 12
        height = 6
        properties = {
          title  = "S3 - Number of Objects"
          region = data.aws_region.current.name
          metrics = [
            ["AWS/S3", "NumberOfObjects", "BucketName", var.raw_bucket_id, "StorageType", "AllStorageTypes", { stat = "Average", period = 86400 }],
            ["AWS/S3", "NumberOfObjects", "BucketName", var.curated_bucket_id, "StorageType", "AllStorageTypes", { stat = "Average", period = 86400 }]
          ]
          view = "timeSeries"
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 13
        width  = 24
        height = 6
        properties = {
          title  = "Glue - Job Run Duration (seconds)"
          region = data.aws_region.current.name
          metrics = [
            for job in var.glue_job_names : ["Glue", "glue.driver.aggregate.elapsedTime", "JobName", job, "Type", "gauge", { stat = "Average", period = 3600 }]
          ]
          view = "timeSeries"
        }
      }
    ]
  })
}

################################################################################
# Data Sources
################################################################################

data "aws_region" "current" {}
