variable "name" {
  type        = string
  description = "Name of the Data Protection backup vault."
}

variable "location" {
  type        = string
  description = "Azure region of the vault. It must be the region of the DIS DB servers."
}

variable "resource_group_id" {
  type        = string
  description = "ID of the DIS resource group of the cluster. It holds the vault and the DIS DB servers."
}

variable "backup_start_time" {
  type        = string
  default     = "2026-12-16T01:00:00+00:00"
  description = "ISO 8601 anchor for the weekly backup. It sets the weekday and the time of day. The default is a Wednesday at 01:00 UTC. The dis-pgsql operator sets the maintenance window of each server to Sunday at 03:00, and Wednesday is three days from that window. A failed backup is then visible on a work day."
  validation {
    condition     = can(formatdate("YYYY", var.backup_start_time))
    error_message = "backup_start_time must be an RFC 3339 timestamp, for example 2026-12-16T01:00:00+00:00."
  }
}

variable "retention_duration" {
  type        = string
  default     = "P12M"
  description = "ISO 8601 duration that the vault keeps each copy (e.g. P12M)."
  validation {
    condition     = can(regex("^P[0-9]+[DWMY]$", var.retention_duration))
    error_message = "retention_duration must be an ISO 8601 duration with one unit, for example P12M."
  }
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Tags applied to the vault."
}
