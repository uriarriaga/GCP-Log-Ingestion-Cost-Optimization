resource "google_logging_project_bucket_config" "default" {
  project        = var.project_id
  location       = var.location
  bucket_id      = "_Default"
  retention_days = var.default_bucket_retention_days
}

resource "google_logging_project_sink" "default" {
  project     = var.project_id
  name        = "_Default"
  destination = "logging.googleapis.com/projects/${var.project_id}/locations/${var.location}/buckets/_Default"
  filter      = "NOT LOG_ID(\"cloudaudit.googleapis.com/activity\") AND NOT LOG_ID(\"externalaudit.googleapis.com/activity\") AND NOT LOG_ID(\"cloudaudit.googleapis.com/system_event\") AND NOT LOG_ID(\"externalaudit.googleapis.com/system_event\") AND NOT LOG_ID(\"cloudaudit.googleapis.com/access_transparency\") AND NOT LOG_ID(\"externalaudit.googleapis.com/access_transparency\")"

  dynamic "exclusions" {
    for_each = var.exclusions
    content {
      name        = exclusions.key
      description = exclusions.value.description
      filter      = exclusions.value.filter
      disabled    = exclusions.value.disabled
    }
  }

  depends_on = [google_logging_project_bucket_config.default]
}

resource "google_logging_project_sink" "gcs_archive" {
  count = var.enable_gcs_archive_sink ? 1 : 0

  project                = var.project_id
  name                   = "finops-gcs-archive"
  destination            = "storage.googleapis.com/${var.archive_bucket_name}"
  filter                 = var.archive_sink_filter
  unique_writer_identity = true
}
