#!/usr/bin/env bash
set -euo pipefail

# Audit Cloud Logging sinks, exclusion filters, and log buckets for one or more GCP projects.

usage() {
  cat <<'EOF'
Usage: audit-log-volume.sh -p <PROJECT_ID> [-p <PROJECT_ID> ...]

Options:
  -p, --project PROJECT_ID   Target GCP project ID (may be specified multiple times).
  -h, --help                 Show this help message and exit.

Requirements:
  - gcloud CLI authenticated with roles/logging.viewer on target projects.

Examples:
  ./scripts/audit-log-volume.sh -p my-gcp-project
  ./scripts/audit-log-volume.sh -p proj-dev -p proj-prod
EOF
}

PROJECTS=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    -p|--project)
      if [[ $# -lt 2 || -z "$2" ]]; then
        echo "Error: missing value for $1" >&2
        usage
        exit 1
      fi
      PROJECTS+=("$2")
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Error: unknown argument '$1'" >&2
      usage
      exit 1
      ;;
  esac
done

if [[ ${#PROJECTS[@]} -eq 0 ]]; then
  echo "Error: at least one --project is required." >&2
  usage
  exit 1
fi

if ! command -v gcloud >/dev/null 2>&1; then
  echo "Error: gcloud CLI not found in PATH." >&2
  exit 1
fi

for project in "${PROJECTS[@]}"; do
  echo "============================================================"
  echo "Project: ${project}"
  echo "============================================================"

  echo ""
  echo "--- Log Buckets & Retention ---"
  gcloud logging buckets list \
    --project="${project}" \
    --format="table(name.basename():label=BUCKET, location, retentionDays, lifecycleState, locked)"

  echo ""
  echo "--- Log Sinks ---"
  gcloud logging sinks list \
    --project="${project}" \
    --format="table(name, destination, disabled, filter)"

  echo ""
  echo "--- _Default Sink Exclusions ---"
  exclusions="$(gcloud logging sinks describe _Default \
    --project="${project}" \
    --format="table(exclusions[].name, exclusions[].disabled, exclusions[].filter)" 2>/dev/null || true)"
  if [[ -n "${exclusions}" ]]; then
    echo "${exclusions}"
  else
    echo "No _Default sink or exclusions found."
  fi

  echo ""
done
