# Operations Runbook

## Table of Contents

1. [Daily Operations](#daily-operations)
2. [Incident Response](#incident-response)
3. [Common Issues](#common-issues)
4. [Maintenance Tasks](#maintenance-tasks)

## Daily Operations

### Verify Pipeline Health

```bash
# Check workflow status
aws glue get-workflow-runs \
  --name lakehouse-${ENV}-daily-pipeline \
  --max-results 5 \
  --query 'Runs[].{Status:Status,Started:StartedOn,Completed:CompletedOn}'

# Check individual job runs
aws glue get-job-runs \
  --job-name lakehouse-${ENV}-bronze-to-silver \
  --max-results 3

# Check Firehose delivery metrics
aws cloudwatch get-metric-statistics \
  --namespace AWS/Firehose \
  --metric-name DeliveryToS3.Success \
  --dimensions Name=DeliveryStreamName,Value=lakehouse-${ENV}-delivery-stream \
  --start-time $(date -u -d '24 hours ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 3600 \
  --statistics Sum
```

### Check Data Quality Reports

```bash
# Get latest quality report
aws s3 cp s3://lakehouse-${ENV}-curated/data-quality-reports/$(date -d yesterday +%Y/%m/%d)/report.json - | jq .
```

## Incident Response

### Glue Job Failure

1. **Check the error:**
   ```bash
   aws glue get-job-run \
     --job-name lakehouse-${ENV}-bronze-to-silver \
     --run-id <RUN_ID> \
     --query 'JobRun.ErrorMessage'
   ```

2. **Check CloudWatch Logs:**
   ```bash
   aws logs get-log-events \
     --log-group-name /aws-glue/jobs/output \
     --log-stream-name <JOB_RUN_ID>
   ```

3. **Common fixes:**
   - Out of memory: Increase worker type or number of workers
   - Timeout: Increase job timeout or optimize query
   - Schema mismatch: Check source data format changes

4. **Restart the workflow:**
   ```bash
   aws glue start-workflow-run --name lakehouse-${ENV}-daily-pipeline
   ```

### Firehose Delivery Failure

1. **Check delivery stream status:**
   ```bash
   aws firehose describe-delivery-stream \
     --delivery-stream-name lakehouse-${ENV}-delivery-stream
   ```

2. **Check error logs:**
   ```bash
   aws logs filter-log-events \
     --log-group-name /aws/kinesisfirehose/lakehouse-${ENV} \
     --start-time $(date -u -d '1 hour ago' +%s000) \
     --filter-pattern "ERROR"
   ```

3. **Check error output prefix in S3:**
   ```bash
   aws s3 ls s3://lakehouse-${ENV}-raw/errors/ --recursive | tail -20
   ```

### S3 Bucket Size Alert

1. **Check bucket metrics:**
   ```bash
   aws cloudwatch get-metric-statistics \
     --namespace AWS/S3 \
     --metric-name BucketSizeBytes \
     --dimensions Name=BucketName,Value=lakehouse-${ENV}-raw Name=StorageType,Value=StandardStorage \
     --start-time $(date -u -d '7 days ago' +%Y-%m-%dT%H:%M:%S) \
     --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
     --period 86400 \
     --statistics Average
   ```

2. **Identify large prefixes:**
   ```bash
   aws s3api list-objects-v2 \
     --bucket lakehouse-${ENV}-raw \
     --prefix data/ \
     --query 'sum(Contents[].Size)' \
     --output text
   ```

3. **Verify lifecycle rules are working:**
   ```bash
   aws s3api get-bucket-lifecycle-configuration \
     --bucket lakehouse-${ENV}-raw
   ```

## Common Issues

### Issue: Crawler finds no new data

**Symptoms:** Crawler runs successfully but no new tables/partitions added.

**Resolution:**
1. Verify data exists in the expected S3 path
2. Check if data format matches configured classifiers
3. Run crawler manually with increased logging:
   ```bash
   aws glue start-crawler --name lakehouse-${ENV}-raw-crawler
   aws glue get-crawler --name lakehouse-${ENV}-raw-crawler --query 'Crawler.LastCrawl'
   ```

### Issue: Athena query timeout

**Symptoms:** Queries exceed the bytes_scanned_cutoff.

**Resolution:**
1. Add partition filters to WHERE clause
2. Use columnar format (Parquet) for large scans
3. Increase cutoff in Terraform variables (requires `terraform apply`)
4. Consider creating pre-aggregated views

### Issue: Lake Formation permission denied

**Symptoms:** User gets "Access Denied" when querying tables.

**Resolution:**
1. Check current permissions:
   ```bash
   aws lakeformation list-permissions \
     --principal DataLakePrincipalIdentifier=<ROLE_ARN>
   ```
2. Verify the table has the correct LF-tags applied
3. Check if IAM policy also grants necessary permissions (both are needed)

## Maintenance Tasks

### Monthly: Review and Rotate KMS Keys

Keys rotate automatically (configured in Terraform), but verify:
```bash
aws kms get-key-rotation-status --key-id alias/lakehouse-${ENV}-lakehouse
```

### Monthly: Review Costs

```bash
# Quick cost check
make cost ENV=${ENV}
```

### Quarterly: Review IAM Policies

```bash
# List attached policies for each role
for role in glue-service-role firehose-delivery-role athena-query-role lakeformation-admin; do
  echo "=== lakehouse-${ENV}-${role} ==="
  aws iam list-attached-role-policies --role-name lakehouse-${ENV}-${role}
  aws iam list-role-policies --role-name lakehouse-${ENV}-${role}
done
```

### Ad-hoc: Force Reprocessing

To reprocess data for a specific date:
```bash
# Reset job bookmark (will reprocess all data)
aws glue reset-job-bookmark --job-name lakehouse-${ENV}-bronze-to-silver

# Or start a workflow run manually
aws glue start-workflow-run --name lakehouse-${ENV}-daily-pipeline
```
