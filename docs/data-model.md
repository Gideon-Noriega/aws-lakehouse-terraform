# Data Model Documentation

## Overview

This document describes the data model across all layers of the lakehouse.

## Bronze Layer (Raw)

### Table: events (raw)

The raw events table stores all ingested events in their original format.

| Column | Type | Description |
|--------|------|-------------|
| event_id | string | Unique identifier for the event |
| event_type | string | Type/category of the event |
| timestamp | string | ISO 8601 timestamp of when event occurred |
| user_id | string | Identifier of the user who generated the event |
| payload | string | JSON-encoded event payload |
| source | string | System that generated the event |
| ingestion_timestamp | timestamp | When the record was ingested into the lake |

**Partitioning:** `year/month/day/hour` (from Firehose dynamic partitioning)

**Format:** GZIP-compressed JSON

## Silver Layer (Curated)

### Table: events (silver)

Cleaned and validated events with proper typing.

| Column | Type | Description |
|--------|------|-------------|
| event_id | string | Unique identifier (deduplicated) |
| event_type | string | Normalized event type |
| timestamp | timestamp | Parsed timestamp |
| user_id | string | User identifier |
| payload | string | Event payload |
| source | string | Source system |
| year | string | Partition key - year |
| month | string | Partition key - month (zero-padded) |
| day | string | Partition key - day (zero-padded) |
| processed_at | timestamp | When the record was processed |

**Partitioning:** `year/month/day`

**Format:** Parquet (Snappy compression)

**Transformations Applied:**
- Schema validation (null columns added for missing fields)
- Type casting (timestamps, numeric fields)
- Deduplication by event_id (latest version kept)
- Null primary key filtering

## Gold Layer (Aggregated)

### Table: daily_event_summary

Daily aggregation of events by type.

| Column | Type | Description |
|--------|------|-------------|
| event_type | string | Event category |
| event_count | long | Number of events |
| unique_users | long | Count of distinct users |
| first_event_at | timestamp | Earliest event timestamp |
| last_event_at | timestamp | Latest event timestamp |
| summary_date | string | Date of the summary (YYYY-MM-DD) |
| generated_at | timestamp | When the aggregation was created |
| year | string | Partition key |
| month | string | Partition key |

**Partitioning:** `year/month`

### Table: user_activity_metrics

Daily user-level activity metrics.

| Column | Type | Description |
|--------|------|-------------|
| user_id | string | User identifier |
| total_events | long | Total events by this user |
| distinct_event_types | long | Number of different event types |
| first_activity | timestamp | First event of the day |
| last_activity | timestamp | Last event of the day |
| session_duration_seconds | long | Time between first and last event |
| event_types | array<string> | Set of event types generated |
| metric_date | string | Date of the metrics (YYYY-MM-DD) |
| generated_at | timestamp | When the metrics were created |
| year | string | Partition key |
| month | string | Partition key |

**Partitioning:** `year/month`

### Table: hourly_throughput

Hourly operational throughput metrics.

| Column | Type | Description |
|--------|------|-------------|
| hour | int | Hour of day (0-23) |
| event_type | string | Event category |
| event_count | long | Number of events in this hour |
| unique_users | long | Distinct users in this hour |
| metric_date | string | Date of the metrics (YYYY-MM-DD) |
| generated_at | timestamp | When the metrics were created |
| year | string | Partition key |
| month | string | Partition key |

**Partitioning:** `year/month`

## Data Sensitivity Classification

| Tag Value | Description | Access Level |
|-----------|-------------|--------------|
| public | Non-sensitive business metrics | All authenticated users |
| internal | Internal business data | Data engineers + analysts |
| restricted | PII, financial data | Data engineers only (column-level) |

## Data Retention Policies

| Layer | Retention | Storage Class Transitions |
|-------|-----------|--------------------------|
| Bronze (Raw) | 365 days (dev), 730 days (prod) | Standard -> IA after 90 days |
| Silver (Curated) | No expiry | Versioning enabled, old versions to IA after 30 days |
| Gold (Aggregated) | No expiry | Versioning enabled |
| Athena Results | 30 days | Automatic cleanup |
| Quality Reports | Indefinite | Part of artifacts bucket |
