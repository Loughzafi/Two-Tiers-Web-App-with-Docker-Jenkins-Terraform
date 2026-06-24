variable "name" {
  description = "Key Vault name (globally unique)."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group name for Key Vault."
  type        = string
}

variable "location" {
  description = "Azure region for Key Vault."
  type        = string
}

variable "tenant_id" {
  description = "Azure tenant ID for Key Vault."
  type        = string
}

variable "sku_name" {
  description = "Key Vault SKU name."
  type        = string
  default     = "standard"
}

variable "purge_protection_enabled" {
  description = "Enable purge protection."
  type        = bool
  default     = false
}

variable "soft_delete_retention_days" {
  description = "Soft delete retention in days."
  type        = number
  default     = 7
}

variable "public_network_access_enabled" {
  description = "Enable public network access."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags applied to Key Vault."
  type        = map(string)
  default     = {}
}
