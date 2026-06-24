variable "name" {
  description = "Container Apps environment name."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group name for Container Apps environment."
  type        = string
}

variable "location" {
  description = "Azure region for Container Apps environment."
  type        = string
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics Workspace ID for environment diagnostics."
  type        = string
}

variable "tags" {
  description = "Tags to apply to Container Apps environment."
  type        = map(string)
  default     = {}
}
