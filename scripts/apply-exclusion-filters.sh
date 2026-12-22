#!/usr/bin/env bash
set -euo pipefail

# Apply curated cost-optimization exclusion filters to the _Default Cloud Logging sink.
# Defaults to dry-run mode. Pass --apply to make changes.

usage() {
  cat <<'EOF'
Usage: apply-exclusion-filters.sh -p <PROJECT_ID> [options]

Options:
  -p, --project PROJECT_ID   Target GCP project ID (required).
  --sink SINK_NAME           Target sink name (default: _Default).
  --preset PRESET            Exclusion preset to apply (default: all).
                             Values: health-checks | debug | lb-2xx | all
  --apply                    Execute gcloud commands (default: dry-run preview).
  -h, --help                 Show this help message and exit.

Safety:
  None of the built-in presets exclude Cloud Audit Logs. Always verify impact
  with bigquery/exclusion_savings_estimate.sql before using --apply in production.

Examples:
  ./scripts/apply-exclusion-filters.sh -p my-gcp-project
  ./scripts/apply-exclusion-filters.sh -p my-gcp-project --preset health-checks --apply
EOF
}

PROJECT=""
SINK="_Default"
PRESET="all"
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
    --sink)
      if [[ $# -lt 2 || -z "$2" ]]; then
        echo "Error: missing value for $1" >&2
        usage
        exit 1
      fi
      SINK="$2"
      shift 2
      ;;
    --preset)
      if [[ $# -lt 2 || -z "$2" ]]; then
        echo "Error: missing value for $1" >&2
        usage
        exit 1
      fi
      PRESET="$2"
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

if [[ -z "${PROJECT}" ]]; then
  echo "Error: --project is required." >&2
  usage
  exit 1
fi

if [[ "${APPLY}" == true ]] && ! command -v gcloud >/dev/null 2>&1; then
  echo "Error: gcloud CLI not found in PATH." >&2
  exit 1
fi

EXCLUSION_ARGS=()

add_exclusion() {
  local name="$1"
  local description="$2"
  local filter="$3"
  EXCLUSION_ARGS+=("--add-exclusion=name=${name},description=${description},filter=${filter}")
}

case "${PRESET}" in
  health-checks)
    add_exclusion \
      "exclude-health-checks" \
      "Exclude GoogleHC and kube-probe health check logs" \
      '(httpRequest.userAgent:"GoogleHC" OR httpRequest.userAgent:"kube-probe") AND NOT logName:"cloudaudit.googleapis.com"'
    ;;
  debug)
    add_exclusion \
      "exclude-debug-logs" \
      "Exclude DEBUG severity logs from default ingestion" \
      'severity=DEBUG AND NOT logName:"cloudaudit.googleapis.com"'
    ;;
  lb-2xx)
    add_exclusion \
      "exclude-lb-2xx" \
      "Exclude HTTP 2xx load balancer request logs" \
      'resource.type="http_load_balancer" AND httpRequest.status>=200 AND httpRequest.status<300'
    ;;
  all)
    add_exclusion \
      "exclude-health-checks" \
      "Exclude GoogleHC and kube-probe health check logs" \
      '(httpRequest.userAgent:"GoogleHC" OR httpRequest.userAgent:"kube-probe") AND NOT logName:"cloudaudit.googleapis.com"'
    add_exclusion \
      "exclude-debug-logs" \
      "Exclude DEBUG severity logs from default ingestion" \
      'severity=DEBUG AND NOT logName:"cloudaudit.googleapis.com"'
    add_exclusion \
      "exclude-lb-2xx" \
      "Exclude HTTP 2xx load balancer request logs" \
      'resource.type="http_load_balancer" AND httpRequest.status>=200 AND httpRequest.status<300'
    ;;
  *)
    echo "Error: unknown preset '${PRESET}'. Use health-checks, debug, lb-2xx, or all." >&2
    exit 1
    ;;
esac

CMD=(
  gcloud logging sinks update "${SINK}"
  --project="${PROJECT}"
  "${EXCLUSION_ARGS[@]}"
)

if [[ "${APPLY}" == false ]]; then
  echo "[DRY-RUN] No changes will be made. Re-run with --apply to execute:"
  printf '  %q' "${CMD[@]}"
  echo ""
  exit 0
fi

echo "Applying exclusion preset '${PRESET}' to sink '${SINK}' in project '${PROJECT}'..."
"${CMD[@]}"
echo "Done."
