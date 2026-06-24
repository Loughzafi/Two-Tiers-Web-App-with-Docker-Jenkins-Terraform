variable "name" {
  description = "Log Analytics Workspace name."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group name for Log Analytics."
  type        = string
}

variable "location" {
  description = "Azure region for Log Analytics."
  type        = string
}

variable "sku" {
  description = "Workspace SKU."
  type        = string
  default     = "PerGB2018"
}

variable "retention_in_days" {
  description = "Log retention in days."
  type        = number
  default     = 30
}

variable "tags" {
  description = "Tags to apply to workspace."
  type        = map(string)
  default     = {}
}
