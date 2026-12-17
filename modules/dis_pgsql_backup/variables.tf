variable "name" {
  type        = string
  description = "The module gives this name to the Data Protection backup vault."
}

variable "location" {
  type        = string
  description = "The module creates the vault in this Azure region. It must be the region of the DIS DB servers."
}

variable "resource_group_id" {
  type        = string
  description = "Give the ID of the DIS resource group of the cluster. The module creates the vault in this group. It also gives the vault identity two roles on this group. The DIS DB servers must be in this group."
}

variable "backup_start_time" {
  type        = string
  default     = "2026-12-16T01:00:00+00:00"
  description = "This RFC 3339 time sets the weekday and the time of day of the weekly backup. The default is a Wednesday at 01:00 UTC. The dis-pgsql operator sets the maintenance window of each server to Sunday at 03:00. Wednesday is more than two days from that window in all time zones. Also, a failed backup then occurs on a work day."
  validation {
    condition     = can(formatdate("YYYY", var.backup_start_time))
    error_message = "backup_start_time must be an RFC 3339 time, for example 2026-12-16T01:00:00+00:00."
  }
}

variable "retention_duration" {
  type        = string
  default     = "P12M"
  description = "The vault keeps each copy for this ISO 8601 duration, for example P12M."
  validation {
    condition     = can(regex("^P[0-9]+[DWMY]$", var.retention_duration))
    error_message = "retention_duration must be an ISO 8601 duration with one unit, for example P12M."
  }
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "The module applies these tags to the vault."
}
