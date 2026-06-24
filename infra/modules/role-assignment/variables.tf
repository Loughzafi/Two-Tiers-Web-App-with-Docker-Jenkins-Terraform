variable "scope" {
  description = "Scope at which the role assignment is applied."
  type        = string
}

variable "role_definition_name" {
  description = "Built-in role definition name."
  type        = string
}

variable "principal_id" {
  description = "Principal ID receiving the role assignment."
  type        = string
}

variable "principal_type" {
  description = "Principal type for the assignment."
  type        = string
  default     = "ServicePrincipal"
}
