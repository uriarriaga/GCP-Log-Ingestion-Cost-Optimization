-- Estimate monthly GiB and USD savings for common candidate Cloud Logging exclusions.
--
-- IMPORTANT:
--   Review each candidate carefully before applying. Never exclude required
--   Cloud Audit Logs (Admin Activity, Policy Denied, or compliance Data Access logs).
--
-- Pricing defaults:
--   $0.50/GiB after the 50 GiB/project/month free tier (Cloud Logging standard ingestion).
--
-- Replace the table placeholder below with your Log Analytics view or sink table:
--   `<PROJECT_ID>.<LOCATION>.<BUCKET_ID>._AllLogs`

DECLARE lookback_days INT64 DEFAULT 7;
DECLARE price_per_gib FLOAT64 DEFAULT 0.50;
DECLARE free_tier_gib_per_month FLOAT64 DEFAULT 50.0;

WITH labeled AS (
  SELECT
    CASE
      WHEN http_request.user_agent LIKE '%GoogleHC%'
        OR http_request.user_agent LIKE '%kube-probe%'
        THEN 'health_checks'
      WHEN resource.type = 'http_load_balancer'
        AND http_request.status BETWEEN 200 AND 299
        THEN 'lb_2xx_requests'
      WHEN severity = 'DEBUG'
        THEN 'debug_severity'
      WHEN resource.type = 'k8s_container'
        AND severity = 'INFO'
        AND text_payload IS NOT NULL
        THEN 'gke_container_info_text'
      ELSE 'other_retained'
    END AS candidate_rule,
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
totals AS (
  SELECT
    SUM(entry_bytes) / POW(1024, 3) * (30.0 / lookback_days) AS total_projected_monthly_gib
  FROM
    labeled
)
SELECT
  l.candidate_rule,
  COUNT(*) AS entry_count,
  ROUND(SUM(l.entry_bytes) / POW(1024, 3) * (30.0 / lookback_days), 2) AS projected_monthly_gib,
  ROUND(
    SAFE_DIVIDE(
      SUM(l.entry_bytes) / POW(1024, 3) * (30.0 / lookback_days),
      t.total_projected_monthly_gib
    ) * 100,
    1
  ) AS pct_of_total_volume,
  ROUND(
    CASE
      WHEN l.candidate_rule = 'other_retained' THEN 0.0
      ELSE (
        GREATEST(t.total_projected_monthly_gib - free_tier_gib_per_month, 0)
        - GREATEST(
            t.total_projected_monthly_gib
            - (SUM(l.entry_bytes) / POW(1024, 3) * (30.0 / lookback_days))
            - free_tier_gib_per_month,
            0
          )
      ) * price_per_gib
    END,
    2
  ) AS est_monthly_savings_usd
FROM
  labeled AS l
CROSS JOIN
  totals AS t
GROUP BY
  l.candidate_rule,
  t.total_projected_monthly_gib
ORDER BY
  projected_monthly_gib DESC;
