variable "name" {
  description = "Container App name."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group name for Container App."
  type        = string
}

variable "container_app_environment_id" {
  description = "Container App environment ID."
  type        = string
}

variable "revision_mode" {
  description = "Container App revision mode: Single or Multiple."
  type        = string
  default     = "Multiple"
}

variable "container_name" {
  description = "Container name within Container App template."
  type        = string
}

variable "image" {
  description = "Container image reference."
  type        = string
}

variable "cpu" {
  description = "CPU cores allocated to container."
  type        = number
  default     = 0.5
}

variable "memory" {
  description = "Memory allocated to container."
  type        = string
  default     = "1Gi"
}

variable "target_port" {
  description = "Ingress target port."
  type        = number
  default     = 3000
}

variable "external_enabled" {
  description = "Expose app publicly."
  type        = bool
  default     = true
}

variable "min_replicas" {
  description = "Minimum replica count."
  type        = number
  default     = 1
}

variable "max_replicas" {
  description = "Maximum replica count."
  type        = number
  default     = 2
}

variable "env_vars" {
  description = "Plain environment variables."
  type = list(object({
    name  = string
    value = string
  }))
  default = []
}

variable "secret_env_vars" {
  description = "Environment variables mapped to secret names."
  type = list(object({
    name        = string
    secret_name = string
  }))
  default = []
}

variable "secrets" {
  description = "Secrets stored on Container App."
  type = list(object({
    name                = string
    value               = optional(string)
    key_vault_secret_id = optional(string)
    identity            = optional(string)
  }))
  default = []
}

variable "registry_server" {
  description = "Container registry server."
  type        = string
  default     = null
}

variable "registry_username" {
  description = "Container registry username."
  type        = string
  default     = null
}

variable "registry_password_secret_name" {
  description = "Secret name used for registry password."
  type        = string
  default     = null
}

variable "registry_use_managed_identity" {
  description = "Use managed identity for registry pull authentication."
  type        = bool
  default     = true
}

variable "registry_identity" {
  description = "Managed identity selector for registry auth."
  type        = string
  default     = "System"
}

variable "tags" {
  description = "Tags to apply to Container App."
  type        = map(string)
  default     = {}
}
