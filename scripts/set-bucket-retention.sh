#!/usr/bin/env bash
set -euo pipefail

# Update retention days on a Cloud Logging bucket.
# Defaults to dry-run mode. Pass --apply to make changes.

usage() {
  cat <<'EOF'
Usage: set-bucket-retention.sh -p <PROJECT_ID> -d <DAYS> [options]

Options:
  -p, --project PROJECT_ID   Target GCP project ID (required).
  -b, --bucket BUCKET_ID     Log bucket ID (default: _Default).
  -l, --location LOCATION    Log bucket location (default: global).
  -d, --retention-days DAYS  Retention period in days, 1-3650 (required).
  --apply                    Execute gcloud command (default: dry-run preview).
  -h, --help                 Show this help message and exit.

Note:
  Cloud Logging includes 30 days of storage free of charge; retention beyond
  30 days incurs storage charges per GiB-month.

Examples:
  ./scripts/set-bucket-retention.sh -p my-gcp-project -d 30
  ./scripts/set-bucket-retention.sh -p my-gcp-project -b custom-archive -l us-central1 -d 90 --apply
EOF
}

PROJECT=""
BUCKET="_Default"
LOCATION="global"
RETENTION_DAYS=""
APPLY=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    -p|--project)
      if [[ $# -lt 2 || -z "$2" ]]; then
        echo "Error: missing value for $1" >&2
        usage
        exit 1
      fi
      PROJECT="$2"
      shift 2
      ;;
    -b|--bucket)
      if [[ $# -lt 2 || -z "$2" ]]; then
        echo "Error: missing value for $1" >&2
        usage
        exit 1
      fi
      BUCKET="$2"
      shift 2
      ;;
    -l|--location)
      if [[ $# -lt 2 || -z "$2" ]]; then
        echo "Error: missing value for $1" >&2
        usage
        exit 1
      fi
      LOCATION="$2"
      shift 2
      ;;
    -d|--retention-days)
      if [[ $# -lt 2 || -z "$2" ]]; then
        echo "Error: missing value for $1" >&2
        usage
        exit 1
      fi
      RETENTION_DAYS="$2"
      shift 2
      ;;
    --apply)
      APPLY=true
      shift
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

if [[ -z "${PROJECT}" || -z "${RETENTION_DAYS}" ]]; then
  echo "Error: --project and --retention-days are required." >&2
  usage
  exit 1
fi

if ! [[ "${RETENTION_DAYS}" =~ ^[0-9]+$ ]] || (( RETENTION_DAYS < 1 || RETENTION_DAYS > 3650 )); then
  echo "Error: --retention-days must be an integer between 1 and 3650." >&2
  exit 1
fi

if [[ "${APPLY}" == true ]] && ! command -v gcloud >/dev/null 2>&1; then
  echo "Error: gcloud CLI not found in PATH." >&2
  exit 1
fi

CMD=(
  gcloud logging buckets update "${BUCKET}"
  --project="${PROJECT}"
  --location="${LOCATION}"
  --retention-days="${RETENTION_DAYS}"
)

if [[ "${APPLY}" == false ]]; then
  echo "[DRY-RUN] No changes will be made. Re-run with --apply to execute:"
  printf '  %q' "${CMD[@]}"
  echo ""
  exit 0
fi

echo "Updating bucket '${BUCKET}' (${LOCATION}) retention to ${RETENTION_DAYS} days in project '${PROJECT}'..."
"${CMD[@]}"
echo "Done."
