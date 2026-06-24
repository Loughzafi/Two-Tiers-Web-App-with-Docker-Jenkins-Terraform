variable "name" {
  description = "Azure Container Registry name (globally unique)."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group name for ACR."
  type        = string
}

variable "location" {
  description = "Azure region for ACR."
  type        = string
}

variable "sku" {
  description = "ACR SKU."
  type        = string
  default     = "Basic"
}

variable "admin_enabled" {
  description = "Enable admin user on ACR."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags to apply to ACR."
  type        = map(string)
  default     = {}
}
