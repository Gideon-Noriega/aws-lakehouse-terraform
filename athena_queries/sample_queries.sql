-- ============================================================================
-- Sample Athena Queries for Lakehouse Analytics
-- ============================================================================
-- Use these queries against the curated database in the lakehouse workgroup.
-- ============================================================================

-- 1. Daily event volume trend (last 30 days)
SELECT
    summary_date,
    SUM(event_count) AS total_events,
    SUM(unique_users) AS total_unique_users
FROM daily_event_summary
WHERE summary_date >= date_format(date_add('day', -30, current_date), '%Y-%m-%d')
GROUP BY summary_date
ORDER BY summary_date;

-- 2. Top event types by volume
SELECT
    event_type,
    SUM(event_count) AS total_events,
    SUM(unique_users) AS total_unique_users,
    ROUND(SUM(event_count) * 100.0 / (SELECT SUM(event_count) FROM daily_event_summary WHERE summary_date >= date_format(date_add('day', -7, current_date), '%Y-%m-%d')), 2) AS pct_of_total
FROM daily_event_summary
WHERE summary_date >= date_format(date_add('day', -7, current_date), '%Y-%m-%d')
GROUP BY event_type
ORDER BY total_events DESC
LIMIT 10;

-- 3. Most active users (yesterday)
SELECT
    user_id,
    total_events,
    distinct_event_types,
    session_duration_seconds,
    ROUND(session_duration_seconds / 60.0, 1) AS session_duration_minutes
FROM user_activity_metrics
WHERE metric_date = date_format(date_add('day', -1, current_date), '%Y-%m-%d')
ORDER BY total_events DESC
LIMIT 20;

-- 4. Hourly traffic pattern (yesterday)
SELECT
    hour,
    SUM(event_count) AS total_events,
    SUM(unique_users) AS unique_users,
    CASE
        WHEN hour BETWEEN 0 AND 5 THEN 'Night'
        WHEN hour BETWEEN 6 AND 11 THEN 'Morning'
        WHEN hour BETWEEN 12 AND 17 THEN 'Afternoon'
        ELSE 'Evening'
    END AS time_of_day
FROM hourly_throughput
WHERE metric_date = date_format(date_add('day', -1, current_date), '%Y-%m-%d')
GROUP BY hour
ORDER BY hour;

-- 5. Week-over-week growth
WITH weekly AS (
    SELECT
        date_format(date_parse(summary_date, '%Y-%m-%d'), '%x-W%v') AS week,
        SUM(event_count) AS total_events
    FROM daily_event_summary
    WHERE summary_date >= date_format(date_add('day', -28, current_date), '%Y-%m-%d')
    GROUP BY date_format(date_parse(summary_date, '%Y-%m-%d'), '%x-W%v')
)
SELECT
    week,
    total_events,
    LAG(total_events) OVER (ORDER BY week) AS prev_week_events,
    ROUND((total_events - LAG(total_events) OVER (ORDER BY week)) * 100.0 / LAG(total_events) OVER (ORDER BY week), 2) AS wow_growth_pct
FROM weekly
ORDER BY week;

-- 6. Data freshness check
SELECT
    MAX(summary_date) AS latest_data_date,
    date_diff('day', date_parse(MAX(summary_date), '%Y-%m-%d'), current_date) AS days_since_latest,
    COUNT(DISTINCT summary_date) AS total_days_available,
    MIN(summary_date) AS earliest_data_date
FROM daily_event_summary;

-- 7. Storage analysis by partition
SELECT
    year,
    month,
    COUNT(*) AS record_count,
    COUNT(DISTINCT day) AS days_with_data
FROM silver_events
GROUP BY year, month
ORDER BY year DESC, month DESC
LIMIT 12;
