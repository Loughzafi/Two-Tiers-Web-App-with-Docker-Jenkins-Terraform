variable "subscription_id" {
  description = "Azure subscription ID for deployment."
  type        = string
}

variable "environment" {
  description = "Environment name."
  type        = string
  default     = "prod"
}

variable "project_name" {
  description = "Project/application name used in tags and naming."
  type        = string
  default     = "two-tier-webapp"
}

variable "location" {
  description = "Azure region."
  type        = string
  default     = "eastus"
}

variable "resource_group_name" {
  description = "Resource group name."
  type        = string
}

variable "acr_name" {
  description = "Azure Container Registry name (lowercase, globally unique)."
  type        = string
}

variable "acr_sku" {
  description = "ACR SKU."
  type        = string
  default     = "Standard"
}

variable "acr_admin_enabled" {
  description = "Enable admin user on ACR."
  type        = bool
  default     = false
}

variable "key_vault_name" {
  description = "Key Vault name for runtime secrets."
  type        = string
}

variable "key_vault_purge_protection_enabled" {
  description = "Enable purge protection for Key Vault."
  type        = bool
  default     = true
}

variable "key_vault_secret_ids" {
  description = "Map of Container App secret names to Key Vault secret IDs."
  type        = map(string)
}

variable "log_analytics_workspace_name" {
  description = "Log Analytics Workspace name."
  type        = string
}

variable "log_retention_days" {
  description = "Log retention in days."
  type        = number
  default     = 90
}

variable "container_app_environment_name" {
  description = "Container Apps Environment name."
  type        = string
}

variable "web_app_name" {
  description = "Container App name for web tier."
  type        = string
}

variable "web_revision_mode" {
  description = "Container App revision mode: Single or Multiple."
  type        = string
  default     = "Multiple"
}

variable "web_image" {
  description = "Container image for the web app."
  type        = string
}

variable "web_target_port" {
  description = "Ingress target port for the web app."
  type        = number
  default     = 3000
}

variable "web_cpu" {
  description = "CPU allocated to web app container."
  type        = number
  default     = 1
}

variable "web_memory" {
  description = "Memory allocated to web app container."
  type        = string
  default     = "2Gi"
}

variable "web_min_replicas" {
  description = "Minimum web app replicas."
  type        = number
  default     = 2
}

variable "web_max_replicas" {
  description = "Maximum web app replicas."
  type        = number
  default     = 6
}

variable "db_host" {
  description = "Database host endpoint."
  type        = string
}

variable "db_port" {
  description = "Database port."
  type        = number
  default     = 3306
}

variable "db_name" {
  description = "Database name."
  type        = string
}

variable "db_user" {
  description = "Database username."
  type        = string
}

variable "tags" {
  description = "Base tags applied to all resources."
  type        = map(string)
  default     = {}
}
