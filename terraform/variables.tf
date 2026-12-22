variable "project_id" {
  description = "GCP project ID where Cloud Logging cost controls will be managed."
  type        = string
}

variable "location" {
  description = "Location of the _Default Cloud Logging bucket."
  type        = string
  default     = "global"
}

variable "default_bucket_retention_days" {
  description = "Retention period (in days) for the _Default log bucket. First 30 days are free."
  type        = number
  default     = 30

  validation {
    condition     = var.default_bucket_retention_days >= 1 && var.default_bucket_retention_days <= 3650
    error_message = "default_bucket_retention_days must be between 1 and 3650."
  }
}

variable "exclusions" {
  description = "Map of exclusion rules to apply to the _Default log sink."
  type = map(object({
    description = string
    filter      = string
    disabled    = optional(bool, false)
  }))
  default = {}
}

variable "enable_gcs_archive_sink" {
  description = "Whether to create a Cloud Storage sink for low-cost long-term log archiving."
  type        = bool
  default     = false
}

variable "archive_bucket_name" {
  description = "Existing GCS bucket name for archive sink destination (required when enable_gcs_archive_sink is true)."
  type        = string
  default     = ""
}

variable "archive_sink_filter" {
  description = "Log filter for entries routed to the GCS archive sink."
  type        = string
  default     = "severity>=INFO AND NOT logName:\"cloudaudit.googleapis.com\""
}
