# GCP Log Ingestion Cost Optimization

[![CI](https://github.com/uriarriaga/GCP-Log-Ingestion-Cost-Optimization/actions/workflows/ci.yml/badge.svg)](https://github.com/uriarriaga/GCP-Log-Ingestion-Cost-Optimization/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Practical BigQuery queries, zero-dependency `gcloud` Bash scripts, and a Terraform starter module to measure, filter, and optimize Google Cloud Logging ingestion and retention costs.

## Workflow

```mermaid
flowchart LR
    A["1. Measure<br/>(BigQuery SQL & Audit Script)"] --> B["2. Estimate<br/>(Exclusion Savings Query)"]
    B --> C["3. Exclude<br/>(Bash Script or Terraform)"]
    C --> D["4. Route / Retain<br/>(GCS Archive & Bucket Retention)"]
```

## Repository Structure

```text
.
├── LICENSE
├── README.md
├── bigquery/
│   ├── billing_log_ingestion_trend.sql   # Daily/SKU cost trend from Billing Export
│   ├── exclusion_savings_estimate.sql    # Estimate GiB & USD saved by candidate rules
│   └── top_log_sources.sql               # Top log names, resource types, and severities
├── scripts/
│   ├── apply-exclusion-filters.sh        # Preview/apply curated _Default sink exclusions
│   ├── audit-log-volume.sh               # Inspect buckets, sinks, and exclusions
│   └── set-bucket-retention.sh           # Preview/update log bucket retention days
└── terraform/
    ├── main.tf                           # _Default bucket, sink exclusions, optional GCS sink
    ├── outputs.tf
    ├── terraform.tfvars.example
    ├── variables.tf
    └── versions.tf
```

## Prerequisites

- **Google Cloud CLI (`gcloud`)** authenticated with access to your target project(s):
  - `roles/logging.viewer` for `scripts/audit-log-volume.sh`
  - `roles/logging.configWriter` to apply exclusions or bucket retention updates
- **BigQuery** access to either:
  - Your Cloud Billing Export table (for `billing_log_ingestion_trend.sql`)
  - Log Analytics (`_AllLogs`) or a BigQuery log export table (for `top_log_sources.sql` and `exclusion_savings_estimate.sql`)
- **Bash** (Linux, macOS, Google Cloud Shell, Git Bash, or WSL on Windows)
- **Terraform `>= 1.5.0`** (optional, for Infrastructure-as-Code management)

## Quickstart

### 1. Measure & Estimate with BigQuery (`bigquery/`)

Replace the `<PLACEHOLDER>` table identifiers in each SQL file and run them in the BigQuery Console or with `bq query`:

- [bigquery/billing_log_ingestion_trend.sql](bigquery/billing_log_ingestion_trend.sql) — Track daily Cloud Logging usage, credits, and net USD cost.
- [bigquery/top_log_sources.sql](bigquery/top_log_sources.sql) — Identify the highest-volume `log_name`, `resource.type`, and `severity` combinations.
- [bigquery/exclusion_savings_estimate.sql](bigquery/exclusion_savings_estimate.sql) — Estimate monthly GiB and USD savings before applying exclusions.

> **Pricing defaults:** Queries default to **$0.50/GiB** after the **50 GiB/project/month** free tier. Adjust `price_per_gib` and `free_tier_gib_per_month` at the top of the query if your contract or region differs.

### 2. Audit & Apply via CLI (`scripts/`)

Mutating scripts **default to dry-run mode** and only make changes when `--apply` is passed.

```bash
# Audit sinks, exclusions, and bucket retention across one or more projects
./scripts/audit-log-volume.sh -p my-gcp-project

# Preview recommended exclusion filters (dry-run)
./scripts/apply-exclusion-filters.sh -p my-gcp-project --preset all

# Apply a specific preset
./scripts/apply-exclusion-filters.sh -p my-gcp-project --preset health-checks --apply

# Preview/update _Default bucket retention (first 30 days are free)
./scripts/set-bucket-retention.sh -p my-gcp-project -d 30
./scripts/set-bucket-retention.sh -p my-gcp-project -d 30 --apply
```

Available presets for `apply-exclusion-filters.sh`: `health-checks`, `debug`, `lb-2xx`, `all`.

### 3. Manage as Code with Terraform (`terraform/`)

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your project_id and desired exclusions

terraform init
terraform plan
terraform apply
```

> **Note:** When adopting the existing `_Default` sink or `_Default` log bucket under Terraform, import them into your state first (`terraform import`) to avoid conflicts. If enabling `enable_gcs_archive_sink`, grant `roles/storage.objectCreator` on the destination bucket to the `gcs_archive_sink_writer_identity` output.

## FinOps Best Practices & Guardrails

- **Never exclude security/audit logs.** Built-in filters explicitly avoid `cloudaudit.googleapis.com` logs; keep Admin Activity and Policy Denied audit logs intact.
- **Measure before excluding.** Always validate volume and monthly savings with `bigquery/exclusion_savings_estimate.sql` before applying exclusions to production.
- **Account for the free tier.** Each project gets 50 GiB/month of Cloud Logging ingestion and 30 days of storage free—prioritize projects that exceed those thresholds.
- **Archive cold logs cheaply.** Instead of paying for extended Cloud Logging bucket retention, route long-term compliance logs to Cloud Storage (Standard → Nearline/Coldline/Archive lifecycle rules).

## Roadmap

- ~~Dependency manifest & CI checks (`shellcheck`, `terraform validate`)~~ — implemented via GitHub Actions ([#4](https://github.com/uriarriaga/GCP-Log-Ingestion-Cost-Optimization/issues/4))
- Optional Python analyzer helper for multi-project reporting — tracked in [#6](https://github.com/uriarriaga/GCP-Log-Ingestion-Cost-Optimization/issues/6)

## Contributing

Contributions are welcome! Please open an issue or pull request with proposed queries, exclusion presets, or Terraform improvements.

## License

MIT License — see [LICENSE](LICENSE).
