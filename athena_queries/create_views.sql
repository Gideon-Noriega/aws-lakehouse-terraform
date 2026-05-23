-- ============================================================================
-- Athena Views for Lakehouse Analytics
-- ============================================================================
-- These views provide convenient access to curated data in the gold layer.
-- Run these against the curated database in the lakehouse workgroup.
-- ============================================================================

-- View: Daily Event Summary (last 30 days)
CREATE OR REPLACE VIEW v_daily_event_summary AS
SELECT
    summary_date,
    event_type,
    event_count,
    unique_users,
    first_event_at,
    last_event_at,
    generated_at
FROM daily_event_summary
WHERE summary_date >= date_format(date_add('day', -30, current_date), '%Y-%m-%d')
ORDER BY summary_date DESC, event_count DESC;

-- View: User Activity (latest metrics per user)
CREATE OR REPLACE VIEW v_user_activity_latest AS
SELECT
    user_id,
    total_events,
    distinct_event_types,
    first_activity,
    last_activity,
    session_duration_seconds,
    event_types,
    metric_date
FROM user_activity_metrics
WHERE metric_date = date_format(date_add('day', -1, current_date), '%Y-%m-%d');

-- View: Hourly Throughput (yesterday)
CREATE OR REPLACE VIEW v_hourly_throughput AS
SELECT
    hour,
    event_type,
    event_count,
    unique_users,
    metric_date
FROM hourly_throughput
WHERE metric_date = date_format(date_add('day', -1, current_date), '%Y-%m-%d')
ORDER BY hour ASC;

-- View: Event Type Distribution (rolling 7 days)
CREATE OR REPLACE VIEW v_event_distribution_7d AS
SELECT
    event_type,
    SUM(event_count) AS total_events,
    SUM(unique_users) AS total_unique_users,
    AVG(event_count) AS avg_daily_events,
    MIN(summary_date) AS period_start,
    MAX(summary_date) AS period_end
FROM daily_event_summary
WHERE summary_date >= date_format(date_add('day', -7, current_date), '%Y-%m-%d')
GROUP BY event_type
ORDER BY total_events DESC;

-- View: Peak Hours Analysis
CREATE OR REPLACE VIEW v_peak_hours AS
SELECT
    hour,
    SUM(event_count) AS total_events,
    SUM(unique_users) AS total_users,
    COUNT(DISTINCT metric_date) AS days_observed,
    ROUND(CAST(SUM(event_count) AS DOUBLE) / COUNT(DISTINCT metric_date), 2) AS avg_events_per_hour
FROM hourly_throughput
WHERE metric_date >= date_format(date_add('day', -7, current_date), '%Y-%m-%d')
GROUP BY hour
ORDER BY avg_events_per_hour DESC;
