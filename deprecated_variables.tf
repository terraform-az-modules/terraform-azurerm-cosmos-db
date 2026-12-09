##-----------------------------------------------------------------------------
## Deprecated variables. They keep working; each one is removed in the next
## major release. Use the standard interface named in the description.
##-----------------------------------------------------------------------------

variable "enable_private_endpoint" {
  type        = bool
  default     = false
  description = "DEPRECATED: use `private_endpoints`. Creates one private endpoint for the account from `private_endpoint_subnet_id` and `private_dns_zone_ids`. Removed in the next major release."
}

variable "diagnostic_settings_enabled" {
  type        = bool
  default     = false
  description = "DEPRECATED: use `diagnostic_settings`. Creates one diagnostic setting sending to `log_analytics_workspace_id`. Removed in the next major release."
}

variable "log_analytics_workspace_id" {
  type        = string
  default     = null
  description = "DEPRECATED: use `diagnostic_settings[*].workspace_resource_id`. Log Analytics workspace for the setting created by `diagnostic_settings_enabled`. Removed in the next major release."
}

variable "diagnostic_logs" {
  type        = list(string)
  default     = ["DataPlaneRequests", "ControlPlaneRequests"]
  description = "DEPRECATED: use `diagnostic_settings[*].log_categories` or `log_groups`. Log categories for the setting created by `diagnostic_settings_enabled`. Removed in the next major release."
}

variable "diagnostic_metrics" {
  type        = list(string)
  default     = ["Requests"]
  description = "DEPRECATED: use `diagnostic_settings[*].metric_categories`. Metric categories for the setting created by `diagnostic_settings_enabled`. Removed in the next major release."
}
