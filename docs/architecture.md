# Architecture Decisions

## Overview

This document captures the key architectural decisions made for the AWS Lakehouse platform.

## ADR-001: Medallion Architecture (Bronze/Silver/Gold)

**Decision:** Implement a three-layer medallion architecture for data organization.

**Rationale:**
- Clear separation of concerns between raw, cleaned, and aggregated data
- Each layer can be independently managed with different retention policies
- Supports both batch and near-real-time processing patterns
- Well-understood pattern in the data engineering community

**Layers:**
- **Bronze (Raw):** Landing zone for all ingested data, stored as-is
- **Silver (Curated):** Cleaned, deduplicated, type-cast data
- **Gold (Aggregated):** Business-level aggregations ready for analytics

## ADR-002: S3 as Primary Storage

**Decision:** Use Amazon S3 as the primary storage layer for all data.

**Rationale:**
- Decouples storage from compute (Athena, Glue, Redshift Spectrum can all access)
- Cost-effective with lifecycle policies and storage classes
- Virtually unlimited storage capacity
- Native integration with all AWS analytics services

## ADR-003: Kinesis Firehose for Ingestion

**Decision:** Use Kinesis Data Firehose as the primary ingestion mechanism.

**Rationale:**
- Fully managed, auto-scaling delivery stream
- Built-in buffering and compression
- Native S3 delivery with dynamic partitioning
- No infrastructure to manage
- Supports data transformation via Lambda (future extension)

**Trade-offs:**
- At-least-once delivery (deduplication needed downstream)
- Limited transformation capabilities compared to Kinesis Data Streams + Lambda

## ADR-004: AWS Glue for ETL Processing

**Decision:** Use AWS Glue for all ETL processing.

**Rationale:**
- Serverless, pay-per-use model
- Built-in Spark runtime with Glue-specific optimizations
- Integrated Data Catalog for schema management
- Job bookmarks for incremental processing
- Workflow orchestration for pipeline management

**Alternatives Considered:**
- EMR: More control but higher operational overhead
- Step Functions + Lambda: Better for simple transformations, not suited for large-scale data processing

## ADR-005: Lake Formation for Governance

**Decision:** Use AWS Lake Formation for data governance and access control.

**Rationale:**
- Centralized permission management across multiple analytics engines
- Tag-based access control for scalable policy management
- Column-level security for PII protection
- Audit logging for compliance

## ADR-006: KMS Encryption for All Data at Rest

**Decision:** Use customer-managed KMS keys for all data encryption.

**Rationale:**
- Full control over key lifecycle and rotation
- Audit trail via CloudTrail
- Cross-account access patterns possible
- Meets compliance requirements for data protection

## ADR-007: VPC Endpoints for Service Communication

**Decision:** Use VPC endpoints for S3 and Glue communication.

**Rationale:**
- Data never traverses the public internet
- Reduced NAT Gateway costs for high-volume S3 traffic
- Better network performance (AWS backbone)
- Security best practice

## ADR-008: Single vs Multi-AZ NAT Gateway

**Decision:** Dev uses single NAT Gateway; Prod uses one per AZ.

**Rationale:**
- Dev: Cost optimization (NAT Gateway costs ~$32/month per gateway)
- Prod: High availability (AZ failure doesn't impact networking)
- Both environments have the same code, just different variable values

## ADR-009: Environment Separation via Terraform Workspaces vs Directories

**Decision:** Use separate directories per environment (not workspaces).

**Rationale:**
- Clearer separation of state files
- Different backend configurations per environment
- Can deploy environments independently
- Easier to understand for team members
- Avoids workspace-related confusion with remote backends

## ADR-010: Monitoring Strategy

**Decision:** CloudWatch for metrics/alarms with SNS for notifications.

**Rationale:**
- Native integration with all AWS services
- No additional tooling required
- Cost-effective for the scale of this platform
- Can be extended with Grafana or third-party tools later
