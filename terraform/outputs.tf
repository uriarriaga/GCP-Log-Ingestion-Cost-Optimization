output "default_bucket_id" {
  description = "Resource ID of the configured _Default log bucket."
  value       = google_logging_project_bucket_config.default.id
}

output "default_sink_writer_identity" {
  description = "Writer identity of the _Default log sink."
  value       = google_logging_project_sink.default.writer_identity
}

output "applied_exclusions" {
  description = "Names of exclusion rules configured on the _Default log sink."
  value       = keys(var.exclusions)
}

output "gcs_archive_sink_writer_identity" {
  description = "Writer identity to grant roles/storage.objectCreator on the archive bucket, if enabled."
  value       = var.enable_gcs_archive_sink ? google_logging_project_sink.gcs_archive[0].writer_identity : null
}
