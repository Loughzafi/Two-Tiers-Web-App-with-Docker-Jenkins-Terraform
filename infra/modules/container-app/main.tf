locals {
  inline_secrets   = [for s in var.secrets : s if try(s.value, null) != null]
  keyvault_secrets = [for s in var.secrets : s if try(s.key_vault_secret_id, null) != null]
}

resource "azurerm_container_app" "this" {
  name                         = var.name
  container_app_environment_id = var.container_app_environment_id
  resource_group_name          = var.resource_group_name
  revision_mode                = var.revision_mode

  identity {
    type = "SystemAssigned"
  }

  dynamic "secret" {
    for_each = local.inline_secrets
    content {
      name  = secret.value.name
      value = secret.value.value
    }
  }

  dynamic "secret" {
    for_each = local.keyvault_secrets
    content {
      name                = secret.value.name
      key_vault_secret_id = secret.value.key_vault_secret_id
      identity            = try(secret.value.identity, "System")
    }
  }

  dynamic "registry" {
    for_each = var.registry_server != null && var.registry_use_managed_identity ? [1] : []
    content {
      server   = var.registry_server
      identity = var.registry_identity
    }
  }

  dynamic "registry" {
    for_each = var.registry_server != null && !var.registry_use_managed_identity && var.registry_username != null && var.registry_password_secret_name != null ? [1] : []
    content {
      server               = var.registry_server
      username             = var.registry_username
      password_secret_name = var.registry_password_secret_name
    }
  }

  template {
    min_replicas = var.min_replicas
    max_replicas = var.max_replicas

    container {
      name   = var.container_name
      image  = var.image
      cpu    = var.cpu
      memory = var.memory

      dynamic "env" {
        for_each = var.env_vars
        content {
          name  = env.value.name
          value = env.value.value
        }
      }

      dynamic "env" {
        for_each = var.secret_env_vars
        content {
          name        = env.value.name
          secret_name = env.value.secret_name
        }
      }
    }
  }

  ingress {
    external_enabled = var.external_enabled
    target_port      = var.target_port

    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  tags = var.tags
}
