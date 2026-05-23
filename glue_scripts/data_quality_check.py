"""
Data Quality Check Job
======================
Python Shell job that validates data quality in the curated layer.
Checks for completeness, freshness, consistency, and anomalies.

Arguments:
    --source_database: Glue catalog database to validate
    --target_bucket: S3 bucket containing the data
    --environment: Environment name (dev/prod)
"""

import json
import sys
from datetime import datetime, timedelta

import boto3
from awsglue.utils import getResolvedOptions

args = getResolvedOptions(sys.argv, ["source_database", "target_bucket", "environment"])

SOURCE_DATABASE = args["source_database"]
TARGET_BUCKET = args["target_bucket"]
ENVIRONMENT = args["environment"]

# AWS clients
s3_client = boto3.client("s3")
glue_client = boto3.client("glue")
cloudwatch_client = boto3.client("cloudwatch")

# Processing date
yesterday = datetime.utcnow() - timedelta(days=1)
CHECK_DATE = yesterday.strftime("%Y-%m-%d")
YEAR = yesterday.strftime("%Y")
MONTH = yesterday.strftime("%m")
DAY = yesterday.strftime("%d")


class DataQualityResult:
    """Container for data quality check results."""

    def __init__(self, check_name, table_name):
        self.check_name = check_name
        self.table_name = table_name
        self.passed = False
        self.details = {}
        self.timestamp = datetime.utcnow().isoformat()

    def to_dict(self):
        return {
            "check_name": self.check_name,
            "table_name": self.table_name,
            "passed": self.passed,
            "details": self.details,
            "timestamp": self.timestamp,
        }


def check_data_freshness(table_name, expected_partition_path):
    """Check that data exists for the expected date."""
    result = DataQualityResult("data_freshness", table_name)

    try:
        response = s3_client.list_objects_v2(
            Bucket=TARGET_BUCKET,
            Prefix=expected_partition_path,
            MaxKeys=1,
        )

        has_data = response.get("KeyCount", 0) > 0
        result.passed = has_data
        result.details = {
            "check_date": CHECK_DATE,
            "partition_path": expected_partition_path,
            "data_exists": has_data,
        }
    except Exception as e:
        result.passed = False
        result.details = {"error": str(e)}

    return result


def check_file_count(table_name, prefix, min_files=1, max_files=10000):
    """Check that the number of files is within expected bounds."""
    result = DataQualityResult("file_count", table_name)

    try:
        paginator = s3_client.get_paginator("list_objects_v2")
        file_count = 0

        for page in paginator.paginate(Bucket=TARGET_BUCKET, Prefix=prefix):
            file_count += page.get("KeyCount", 0)

        result.passed = min_files <= file_count <= max_files
        result.details = {
            "file_count": file_count,
            "min_expected": min_files,
            "max_expected": max_files,
            "prefix": prefix,
        }
    except Exception as e:
        result.passed = False
        result.details = {"error": str(e)}

    return result


def check_file_sizes(table_name, prefix, min_size_bytes=100, max_size_bytes=1073741824):
    """Check that file sizes are within expected bounds."""
    result = DataQualityResult("file_sizes", table_name)

    try:
        response = s3_client.list_objects_v2(
            Bucket=TARGET_BUCKET,
            Prefix=prefix,
            MaxKeys=100,
        )

        if response.get("KeyCount", 0) == 0:
            result.passed = False
            result.details = {"error": "No files found"}
            return result

        sizes = [obj["Size"] for obj in response.get("Contents", [])]
        min_size = min(sizes) if sizes else 0
        max_size = max(sizes) if sizes else 0
        avg_size = sum(sizes) / len(sizes) if sizes else 0

        result.passed = all(min_size_bytes <= s <= max_size_bytes for s in sizes)
        result.details = {
            "file_count": len(sizes),
            "min_size_bytes": min_size,
            "max_size_bytes": max_size,
            "avg_size_bytes": round(avg_size, 2),
            "total_size_bytes": sum(sizes),
        }
    except Exception as e:
        result.passed = False
        result.details = {"error": str(e)}

    return result


def check_catalog_table_exists(database, table_name):
    """Check that a table exists in the Glue Data Catalog."""
    result = DataQualityResult("catalog_table_exists", table_name)

    try:
        response = glue_client.get_table(DatabaseName=database, Name=table_name)
        result.passed = True
        result.details = {
            "database": database,
            "table": table_name,
            "last_updated": str(response["Table"].get("UpdateTime", "unknown")),
            "storage_location": response["Table"].get("StorageDescriptor", {}).get("Location", "unknown"),
        }
    except glue_client.exceptions.EntityNotFoundException:
        result.passed = False
        result.details = {"error": f"Table {database}.{table_name} not found"}
    except Exception as e:
        result.passed = False
        result.details = {"error": str(e)}

    return result


def publish_metrics(results):
    """Publish data quality metrics to CloudWatch."""
    metric_data = []

    for result in results:
        metric_data.append(
            {
                "MetricName": "DataQualityCheckResult",
                "Dimensions": [
                    {"Name": "Environment", "Value": ENVIRONMENT},
                    {"Name": "CheckName", "Value": result.check_name},
                    {"Name": "TableName", "Value": result.table_name},
                ],
                "Value": 1.0 if result.passed else 0.0,
                "Unit": "None",
                "Timestamp": datetime.utcnow(),
            }
        )

    if metric_data:
        try:
            cloudwatch_client.put_metric_data(
                Namespace="Lakehouse/DataQuality",
                MetricData=metric_data,
            )
            print(f"Published {len(metric_data)} metrics to CloudWatch")
        except Exception as e:
            print(f"Failed to publish metrics: {str(e)}")


def save_report(results):
    """Save the quality report to S3."""
    report = {
        "check_date": CHECK_DATE,
        "environment": ENVIRONMENT,
        "generated_at": datetime.utcnow().isoformat(),
        "total_checks": len(results),
        "passed": sum(1 for r in results if r.passed),
        "failed": sum(1 for r in results if not r.passed),
        "results": [r.to_dict() for r in results],
    }

    report_key = f"data-quality-reports/{YEAR}/{MONTH}/{DAY}/report.json"

    try:
        s3_client.put_object(
            Bucket=TARGET_BUCKET,
            Key=report_key,
            Body=json.dumps(report, indent=2, default=str),
            ContentType="application/json",
        )
        print(f"Saved quality report to s3://{TARGET_BUCKET}/{report_key}")
    except Exception as e:
        print(f"Failed to save report: {str(e)}")


# Main execution
print("=" * 60)
print("Data Quality Check Job Started")
print(f"Check Date: {CHECK_DATE}")
print(f"Database: {SOURCE_DATABASE}")
print(f"Environment: {ENVIRONMENT}")
print("=" * 60)

results = []

# Silver layer checks
silver_events_path = f"silver/events/year={YEAR}/month={MONTH}/day={DAY}/"
results.append(check_data_freshness("silver_events", silver_events_path))
results.append(check_file_count("silver_events", silver_events_path))
results.append(check_file_sizes("silver_events", silver_events_path))

# Gold layer checks
gold_summary_path = f"gold/daily_event_summary/year={YEAR}/month={MONTH}/"
results.append(check_data_freshness("gold_daily_summary", gold_summary_path))
results.append(check_file_count("gold_daily_summary", gold_summary_path))

gold_user_path = f"gold/user_activity_metrics/year={YEAR}/month={MONTH}/"
results.append(check_data_freshness("gold_user_metrics", gold_user_path))

# Catalog checks
results.append(check_catalog_table_exists(SOURCE_DATABASE, "events"))

# Publish results
publish_metrics(results)
save_report(results)

# Summary
passed = sum(1 for r in results if r.passed)
failed = sum(1 for r in results if not r.passed)
total = len(results)

print("\n" + "=" * 60)
print(f"Data Quality Check Summary: {passed}/{total} passed, {failed}/{total} failed")
print("=" * 60)

for r in results:
    status = "PASS" if r.passed else "FAIL"
    print(f"  [{status}] {r.check_name} - {r.table_name}")
    if not r.passed:
        print(f"         Details: {r.details}")

if failed > 0:
    print(f"\nWARNING: {failed} quality check(s) failed!")
    # In production, you might want to raise an exception here
    # to trigger the alarm
    # raise Exception(f"{failed} data quality checks failed")

print("\nData Quality Check Job Completed")
