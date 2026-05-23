"""
Bronze to Silver ETL Job
========================
Reads raw (bronze) data from S3, performs schema validation, deduplication,
type casting, and writes cleaned data to the curated (silver) layer in Parquet format.

Arguments:
    --source_database: Glue catalog database for raw data
    --target_database: Glue catalog database for curated data
    --source_bucket: S3 bucket containing raw data
    --target_bucket: S3 bucket for curated output
"""

import sys
from datetime import datetime

from awsglue.context import GlueContext
from awsglue.dynamicframe import DynamicFrame
from awsglue.job import Job
from awsglue.transforms import *
from awsglue.utils import getResolvedOptions
from pyspark.context import SparkContext
from pyspark.sql import functions as F
from pyspark.sql.types import (
    DoubleType,
    LongType,
    StringType,
    StructField,
    StructType,
    TimestampType,
)

# Initialize Glue context
args = getResolvedOptions(
    sys.argv,
    [
        "JOB_NAME",
        "source_database",
        "target_database",
        "source_bucket",
        "target_bucket",
    ],
)

sc = SparkContext()
glueContext = GlueContext(sc)
spark = glueContext.spark_session
job = Job(glueContext)
job.init(args["JOB_NAME"], args)

# Configuration
SOURCE_DATABASE = args["source_database"]
TARGET_DATABASE = args["target_database"]
SOURCE_BUCKET = args["source_bucket"]
TARGET_BUCKET = args["target_bucket"]


def get_processing_date():
    """Get the processing date for partitioning."""
    now = datetime.utcnow()
    return now.strftime("%Y"), now.strftime("%m"), now.strftime("%d")


def read_raw_data(database, table_name):
    """Read data from the raw layer via Glue Data Catalog."""
    try:
        dynamic_frame = glueContext.create_dynamic_frame.from_catalog(
            database=database,
            table_name=table_name,
            transformation_ctx=f"read_{table_name}",
        )
        return dynamic_frame
    except Exception as e:
        print(f"Error reading table {table_name}: {str(e)}")
        return None


def validate_schema(df, expected_columns):
    """Validate that required columns exist in the DataFrame."""
    existing_columns = set(df.columns)
    missing_columns = set(expected_columns) - existing_columns

    if missing_columns:
        print(f"WARNING: Missing columns: {missing_columns}")
        # Add missing columns as null
        for col in missing_columns:
            df = df.withColumn(col, F.lit(None).cast(StringType()))

    return df


def deduplicate(df, key_columns, order_column="ingestion_timestamp"):
    """Remove duplicate records, keeping the latest version."""
    from pyspark.sql.window import Window

    window = Window.partitionBy(*key_columns).orderBy(F.col(order_column).desc())
    df_deduped = df.withColumn("_row_num", F.row_number().over(window))
    df_deduped = df_deduped.filter(F.col("_row_num") == 1).drop("_row_num")

    return df_deduped


def cast_types(df, type_mapping):
    """Cast columns to specified types."""
    for column, target_type in type_mapping.items():
        if column in df.columns:
            df = df.withColumn(column, F.col(column).cast(target_type))
    return df


def add_metadata(df):
    """Add processing metadata columns."""
    df = df.withColumn("processed_at", F.current_timestamp())
    df = df.withColumn("processing_date", F.current_date())
    df = df.withColumn(
        "data_quality_score",
        F.lit(1.0)
        - (
            F.sum(
                F.when(F.col(c).isNull(), F.lit(1)).otherwise(F.lit(0))
                for c in df.columns
                if c not in ["processed_at", "processing_date", "data_quality_score"]
            )
            / F.lit(len(df.columns))
        ),
    )
    return df


def write_to_silver(df, target_path, partition_columns=None):
    """Write processed data to the silver layer in Parquet format."""
    writer = df.write.mode("append").format("parquet")

    if partition_columns:
        writer = writer.partitionBy(*partition_columns)

    writer.save(target_path)
    print(f"Successfully wrote data to {target_path}")


def process_events_table():
    """Process the events table from bronze to silver."""
    print("Processing events table...")

    # Read raw data
    raw_frame = read_raw_data(SOURCE_DATABASE, "events")
    if raw_frame is None or raw_frame.count() == 0:
        print("No data found in events table, skipping...")
        return

    # Convert to DataFrame for processing
    df = raw_frame.toDF()
    initial_count = df.count()
    print(f"Read {initial_count} records from raw events")

    # Schema validation
    expected_columns = [
        "event_id",
        "event_type",
        "timestamp",
        "user_id",
        "payload",
        "source",
    ]
    df = validate_schema(df, expected_columns)

    # Type casting
    type_mapping = {
        "event_id": StringType(),
        "timestamp": TimestampType(),
        "user_id": StringType(),
        "payload": StringType(),
    }
    df = cast_types(df, type_mapping)

    # Filter out records with null primary keys
    df = df.filter(F.col("event_id").isNotNull() & F.col("timestamp").isNotNull())

    # Deduplication
    df = deduplicate(df, key_columns=["event_id"])

    # Add partitioning columns
    df = df.withColumn("year", F.year(F.col("timestamp")).cast(StringType()))
    df = df.withColumn("month", F.lpad(F.month(F.col("timestamp")).cast(StringType()), 2, "0"))
    df = df.withColumn("day", F.lpad(F.dayofmonth(F.col("timestamp")).cast(StringType()), 2, "0"))

    # Add metadata
    df = df.withColumn("processed_at", F.current_timestamp())

    final_count = df.count()
    print(f"After processing: {final_count} records (removed {initial_count - final_count} duplicates/invalid)")

    # Write to silver layer
    target_path = f"s3://{TARGET_BUCKET}/silver/events/"
    write_to_silver(df, target_path, partition_columns=["year", "month", "day"])


# Main execution
print("=" * 60)
print("Bronze to Silver ETL Job Started")
print(f"Source Database: {SOURCE_DATABASE}")
print(f"Target Database: {TARGET_DATABASE}")
print(f"Source Bucket: {SOURCE_BUCKET}")
print(f"Target Bucket: {TARGET_BUCKET}")
print("=" * 60)

process_events_table()

print("=" * 60)
print("Bronze to Silver ETL Job Completed Successfully")
print("=" * 60)

job.commit()
