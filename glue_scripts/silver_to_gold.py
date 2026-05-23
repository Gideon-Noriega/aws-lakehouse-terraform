"""
Silver to Gold Aggregation Job
===============================
Reads cleaned data from the silver layer and creates business-level
aggregations for the gold layer, optimized for analytics consumption.

Arguments:
    --source_database: Glue catalog database for curated data
    --target_database: Glue catalog database for curated data (same)
    --target_bucket: S3 bucket for gold output
"""

import sys
from datetime import datetime, timedelta

from awsglue.context import GlueContext
from awsglue.job import Job
from awsglue.utils import getResolvedOptions
from pyspark.context import SparkContext
from pyspark.sql import functions as F
from pyspark.sql.window import Window

# Initialize Glue context
args = getResolvedOptions(
    sys.argv,
    ["JOB_NAME", "source_database", "target_database", "target_bucket"],
)

sc = SparkContext()
glueContext = GlueContext(sc)
spark = glueContext.spark_session
job = Job(glueContext)
job.init(args["JOB_NAME"], args)

# Configuration
SOURCE_DATABASE = args["source_database"]
TARGET_DATABASE = args["target_database"]
TARGET_BUCKET = args["target_bucket"]

# Processing window: yesterday's data
yesterday = datetime.utcnow() - timedelta(days=1)
YEAR = yesterday.strftime("%Y")
MONTH = yesterday.strftime("%m")
DAY = yesterday.strftime("%d")


def create_daily_event_summary():
    """Create daily aggregated event summary for the gold layer."""
    print(f"Creating daily event summary for {YEAR}-{MONTH}-{DAY}...")

    # Read silver events data
    silver_path = f"s3://{TARGET_BUCKET}/silver/events/year={YEAR}/month={MONTH}/day={DAY}/"

    try:
        df = spark.read.parquet(silver_path)
    except Exception as e:
        print(f"No data found for {YEAR}-{MONTH}-{DAY}: {str(e)}")
        return

    record_count = df.count()
    print(f"Read {record_count} records from silver layer")

    if record_count == 0:
        print("No records to process, skipping...")
        return

    # Daily event summary by type
    daily_summary = df.groupBy("event_type").agg(
        F.count("*").alias("event_count"),
        F.countDistinct("user_id").alias("unique_users"),
        F.min("timestamp").alias("first_event_at"),
        F.max("timestamp").alias("last_event_at"),
    )

    # Add metadata
    daily_summary = daily_summary.withColumn("summary_date", F.lit(f"{YEAR}-{MONTH}-{DAY}"))
    daily_summary = daily_summary.withColumn("generated_at", F.current_timestamp())
    daily_summary = daily_summary.withColumn("year", F.lit(YEAR))
    daily_summary = daily_summary.withColumn("month", F.lit(MONTH))

    # Write to gold layer
    gold_path = f"s3://{TARGET_BUCKET}/gold/daily_event_summary/"
    daily_summary.write.mode("append").partitionBy("year", "month").parquet(gold_path)

    print(f"Wrote {daily_summary.count()} summary records to gold layer")


def create_user_activity_metrics():
    """Create user-level activity metrics for the gold layer."""
    print(f"Creating user activity metrics for {YEAR}-{MONTH}-{DAY}...")

    # Read silver events data
    silver_path = f"s3://{TARGET_BUCKET}/silver/events/year={YEAR}/month={MONTH}/day={DAY}/"

    try:
        df = spark.read.parquet(silver_path)
    except Exception as e:
        print(f"No data found for user metrics: {str(e)}")
        return

    if df.count() == 0:
        return

    # User activity metrics
    user_metrics = df.groupBy("user_id").agg(
        F.count("*").alias("total_events"),
        F.countDistinct("event_type").alias("distinct_event_types"),
        F.min("timestamp").alias("first_activity"),
        F.max("timestamp").alias("last_activity"),
        F.collect_set("event_type").alias("event_types"),
    )

    # Calculate session duration (time between first and last event)
    user_metrics = user_metrics.withColumn(
        "session_duration_seconds",
        F.unix_timestamp("last_activity") - F.unix_timestamp("first_activity"),
    )

    # Add metadata
    user_metrics = user_metrics.withColumn("metric_date", F.lit(f"{YEAR}-{MONTH}-{DAY}"))
    user_metrics = user_metrics.withColumn("generated_at", F.current_timestamp())
    user_metrics = user_metrics.withColumn("year", F.lit(YEAR))
    user_metrics = user_metrics.withColumn("month", F.lit(MONTH))

    # Write to gold layer
    gold_path = f"s3://{TARGET_BUCKET}/gold/user_activity_metrics/"
    user_metrics.write.mode("append").partitionBy("year", "month").parquet(gold_path)

    print(f"Wrote {user_metrics.count()} user metric records to gold layer")


def create_hourly_throughput():
    """Create hourly throughput metrics for operational monitoring."""
    print(f"Creating hourly throughput metrics for {YEAR}-{MONTH}-{DAY}...")

    silver_path = f"s3://{TARGET_BUCKET}/silver/events/year={YEAR}/month={MONTH}/day={DAY}/"

    try:
        df = spark.read.parquet(silver_path)
    except Exception as e:
        print(f"No data found for throughput metrics: {str(e)}")
        return

    if df.count() == 0:
        return

    # Hourly throughput
    hourly = df.withColumn("hour", F.hour("timestamp"))
    hourly_metrics = hourly.groupBy("hour", "event_type").agg(
        F.count("*").alias("event_count"),
        F.countDistinct("user_id").alias("unique_users"),
    )

    # Add metadata
    hourly_metrics = hourly_metrics.withColumn("metric_date", F.lit(f"{YEAR}-{MONTH}-{DAY}"))
    hourly_metrics = hourly_metrics.withColumn("generated_at", F.current_timestamp())
    hourly_metrics = hourly_metrics.withColumn("year", F.lit(YEAR))
    hourly_metrics = hourly_metrics.withColumn("month", F.lit(MONTH))

    # Write to gold layer
    gold_path = f"s3://{TARGET_BUCKET}/gold/hourly_throughput/"
    hourly_metrics.write.mode("append").partitionBy("year", "month").parquet(gold_path)

    print(f"Wrote {hourly_metrics.count()} hourly throughput records to gold layer")


# Main execution
print("=" * 60)
print("Silver to Gold Aggregation Job Started")
print(f"Processing Date: {YEAR}-{MONTH}-{DAY}")
print(f"Target Bucket: {TARGET_BUCKET}")
print("=" * 60)

create_daily_event_summary()
create_user_activity_metrics()
create_hourly_throughput()

print("=" * 60)
print("Silver to Gold Aggregation Job Completed Successfully")
print("=" * 60)

job.commit()
