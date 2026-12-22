-- Daily Cloud Logging ingestion volume and net cost trend from GCP Cloud Billing Export.
--
-- Prerequisites:
--   Standard or Detailed Cloud Billing export to BigQuery enabled.
--
-- Replace the table placeholder below with your billing export table:
--   `<BILLING_PROJECT_ID>.<BILLING_DATASET>.gcp_billing_export_v1_<BILLING_ACCOUNT_ID>`

DECLARE lookback_days INT64 DEFAULT 30;

SELECT
  DATE(usage_start_time) AS usage_date,
  project.id AS project_id,
  sku.description AS sku_description,
  -- Convert bytes/usage units to GiB when unit is byte-seconds or gibibytes as billed
  ROUND(SUM(usage.amount_in_pricing_units), 2) AS usage_pricing_units,
  usage.pricing_unit AS pricing_unit,
  ROUND(SUM(cost), 2) AS gross_cost_usd,
  ROUND(SUM(IFNULL((SELECT SUM(c.amount) FROM UNNEST(credits) AS c), 0)), 2) AS credits_usd,
  ROUND(
    SUM(cost) + SUM(IFNULL((SELECT SUM(c.amount) FROM UNNEST(credits) AS c), 0)),
    2
  ) AS net_cost_usd
FROM
  `<BILLING_PROJECT_ID>.<BILLING_DATASET>.gcp_billing_export_v1_<BILLING_ACCOUNT_ID>`
WHERE
  service.description = 'Cloud Logging'
  AND usage_start_time >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL lookback_days DAY)
GROUP BY
  usage_date,
  project_id,
  sku_description,
  pricing_unit
ORDER BY
  usage_date DESC,
  net_cost_usd DESC;
