-- Rank top Cloud Logging sources by approximate payload size and estimated cost.
--
-- Prerequisites:
--   Log Analytics enabled on your log bucket (querying `_AllLogs` view) OR a
--   BigQuery log sink table exported from Cloud Logging.
--
-- Replace the table placeholder below with your Log Analytics view or sink table:
--   `<PROJECT_ID>.<LOCATION>.<BUCKET_ID>._AllLogs`

DECLARE lookback_days INT64 DEFAULT 7;
DECLARE price_per_gib FLOAT64 DEFAULT 0.50;
DECLARE free_tier_gib_per_month FLOAT64 DEFAULT 50.0;

WITH log_sizes AS (
  SELECT
    log_name,
    resource.type AS resource_type,
    severity,
    -- Approximate JSON entry size in bytes
    BYTE_LENGTH(TO_JSON_STRING(STRUCT(
      json_payload,
      text_payload,
      proto_payload,
      http_request,
      labels
    ))) AS entry_bytes
  FROM
    `<PROJECT_ID>.<LOCATION>.<BUCKET_ID>._AllLogs`
  WHERE
    timestamp >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL lookback_days DAY)
),
aggregated AS (
  SELECT
    log_name,
    resource_type,
    severity,
    COUNT(*) AS entry_count,
    SUM(entry_bytes) AS total_bytes,
    (SUM(entry_bytes) / POW(1024, 3)) * (30.0 / lookback_days) AS projected_monthly_gib
  FROM
    log_sizes
  GROUP BY
    log_name,
    resource_type,
    severity
)
SELECT
  log_name,
  resource_type,
  severity,
  entry_count,
  ROUND(total_bytes / POW(1024, 3), 3) AS observed_gib,
  ROUND(projected_monthly_gib, 2) AS projected_monthly_gib,
  ROUND(
    GREATEST(projected_monthly_gib - free_tier_gib_per_month, 0) * price_per_gib,
    2
  ) AS est_monthly_cost_above_free_tier_usd
FROM
  aggregated
ORDER BY
  projected_monthly_gib DESC
LIMIT 25;
