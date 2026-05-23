# AWS Lakehouse Infrastructure - Terraform

Production-grade Infrastructure-as-Code for a modern AWS Lakehouse platform, implementing the medallion architecture (Bronze/Silver/Gold) with comprehensive data governance, monitoring, and security.

## Architecture

```
                         +-------------------+
                         |   Data Sources    |
                         | (APIs, DBs, IoT)  |
                         +---------+---------+
                                   |
                                   v
                    +------------------------------+
                    |      Kinesis Firehose        |
                    |  (Ingestion + Partitioning)  |
                    +------------------------------+
                                   |
                                   v
              +--------------------------------------------+
              |           S3 - Raw (Bronze Layer)          |
              |   Partitioned: year/month/day/hour         |
              |   Lifecycle: IA 90d, Expire 365d           |
              +--------------------------------------------+
                                   |
                                   v
              +--------------------------------------------+
              |          AWS Glue ETL Jobs                 |
              |   bronze_to_silver.py (PySpark)            |
              |   - Schema validation                     |
              |   - Deduplication                         |
              |   - Type casting                          |
              +--------------------------------------------+
                                   |
                                   v
              +--------------------------------------------+
              |         S3 - Curated (Gold Layer)          |
              |   Parquet format, versioning enabled       |
              |   Partitioned by business keys             |
              +--------------------------------------------+
                                   |
                    +--------------+--------------+
                    |              |              |
                    v              v              v
          +-----------+    +-----------+    +----------------+
          |  Athena   |    | Redshift  |    | Lake Formation |
          | Workgroup |    | Spectrum  |    |  (Governance)  |
          +-----------+    +-----------+    +----------------+
                    |
                    v
          +-------------------+
          |    QuickSight     |
          |   (Dashboards)    |
          +-------------------+
```

## Module Dependency Graph

```
security (KMS + IAM)
    |
    +---> storage (S3 buckets)
    |         |
    |         +---> catalog (Glue databases + crawlers)
    |         |         |
    |         |         +---> processing (Glue ETL jobs)
    |         |         |
    |         |         +---> governance (Lake Formation)
    |         |
    |         +---> ingestion (Kinesis Firehose)
    |         |
    |         +---> query (Athena workgroups)
    |
    +---> networking (VPC + endpoints)
    |
    +---> monitoring (CloudWatch + SNS)
```

## Prerequisites

- [Terraform](https://www.terraform.io/downloads) >= 1.5.0
- [AWS CLI](https://aws.amazon.com/cli/) v2, configured with appropriate credentials
- [tfenv](https://github.com/tfutils/tfenv) (recommended for version management)
- [tflint](https://github.com/terraform-linters/tflint) (optional, for linting)
- [infracost](https://www.infracost.io/) (optional, for cost estimation)

## Quick Start

```bash
# Clone the repository
git clone <repo-url>
cd aws-lakehouse-terraform

# Initialize dev environment
make init ENV=dev

# Review planned changes
make plan ENV=dev

# Apply infrastructure
make apply ENV=dev

# Destroy when done (dev only)
make destroy ENV=dev
```

## Project Structure

```
aws-lakehouse-terraform/
├── environments/           # Environment-specific configurations
│   ├── dev/               # Development (smaller instances, lower limits)
│   └── prod/              # Production (HA, encryption, stricter policies)
├── modules/               # Reusable Terraform modules
│   ├── networking/        # VPC, subnets, endpoints, NAT
│   ├── storage/           # S3 buckets (raw/curated/artifacts)
│   ├── catalog/           # Glue Data Catalog, crawlers
│   ├── ingestion/         # Kinesis Firehose delivery streams
│   ├── processing/        # Glue ETL jobs, workflows
│   ├── query/             # Athena workgroups, named queries
│   ├── governance/        # Lake Formation permissions
│   ├── security/          # IAM roles, KMS keys
│   └── monitoring/        # CloudWatch dashboards, alarms, SNS
├── glue_scripts/          # PySpark ETL job scripts
├── athena_queries/        # SQL views and sample queries
├── docs/                  # Architecture and operational docs
└── tests/                 # Infrastructure tests
```

## Environments

| Environment | Purpose | Key Differences |
|-------------|---------|-----------------|
| dev | Development & testing | Smaller instances, relaxed limits, shorter retention |
| prod | Production workloads | HA, strict security, full monitoring, longer retention |

## Cost Estimation

Approximate monthly costs (dev environment, us-east-1):

| Service | Estimated Cost |
|---------|---------------|
| S3 Storage (100GB) | ~$2.30 |
| Kinesis Firehose | ~$15-30 |
| Glue ETL (2 DPU, 30min/day) | ~$13 |
| Glue Crawlers | ~$5 |
| Athena Queries (50GB/month) | ~$2.50 |
| NAT Gateway | ~$32 |
| CloudWatch | ~$5 |
| KMS | ~$1 |
| **Total (dev)** | **~$75-90/month** |

Production costs scale with data volume and query frequency. Use `make cost` for detailed estimates.

## Security Considerations

- All S3 buckets encrypted with customer-managed KMS keys (automatic rotation)
- VPC endpoints for S3 and Glue (no internet traversal for data)
- Least-privilege IAM policies per service role
- Lake Formation for fine-grained column-level access control
- Tag-based access control (sensitivity: public, internal, restricted)
- All public access explicitly blocked on S3 buckets
- State files stored in encrypted S3 with DynamoDB locking

## CI/CD Integration

This project is designed for GitHub Actions integration:

```yaml
# .github/workflows/terraform.yml (placeholder)
name: Terraform
on:
  pull_request:
    branches: [main]
  push:
    branches: [main]

jobs:
  terraform:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: hashicorp/setup-terraform@v3
      - run: make init ENV=dev
      - run: make plan ENV=dev
      # Apply only on merge to main
      - run: make apply ENV=dev
        if: github.ref == 'refs/heads/main'
```

## Available Make Commands

```
make help       # Show all available commands
make init       # Initialize Terraform (ENV=dev|prod)
make plan       # Plan infrastructure changes
make apply      # Apply infrastructure changes
make destroy    # Destroy infrastructure
make validate   # Validate all configurations
make fmt        # Format Terraform files
make lint       # Run tflint
make clean      # Remove generated files
make cost       # Estimate costs with infracost
make docs       # Generate module documentation
```

## Contributing

1. Create a feature branch from `main`
2. Make changes in the appropriate module
3. Run `make fmt` and `make validate`
4. Submit a pull request with description of changes
5. Ensure CI passes before merging

## License

Private - Internal Use Only
