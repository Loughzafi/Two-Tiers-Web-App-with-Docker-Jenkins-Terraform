terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }

  backend "azurerm" {}
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}

data "azurerm_client_config" "current" {}

locals {
  tags = merge(var.tags, {
    environment = var.environment
    project     = var.project_name
    managed_by  = "terraform"
  })
}

module "resource_group" {
  source   = "../../modules/resource-group"
  name     = var.resource_group_name
  location = var.location
  tags     = local.tags
}

module "acr" {
  source              = "../../modules/acr"
  name                = var.acr_name
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
  sku                 = var.acr_sku
  admin_enabled       = var.acr_admin_enabled
  tags                = local.tags
}

module "log_analytics" {
  source              = "../../modules/log-analytics"
  name                = var.log_analytics_workspace_name
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
  retention_in_days   = var.log_retention_days
  tags                = local.tags
}

module "key_vault" {
  source                   = "../../modules/key-vault"
  name                     = var.key_vault_name
  resource_group_name      = module.resource_group.name
  location                 = module.resource_group.location
  tenant_id                = data.azurerm_client_config.current.tenant_id
  purge_protection_enabled = var.key_vault_purge_protection_enabled
  tags                     = local.tags
}

module "container_app_environment" {
  source                     = "../../modules/container-app-env"
  name                       = var.container_app_environment_name
  resource_group_name        = module.resource_group.name
  location                   = module.resource_group.location
  log_analytics_workspace_id = module.log_analytics.id
  tags                       = local.tags
}

module "web_app" {
  source                       = "../../modules/container-app"
  name                         = var.web_app_name
  resource_group_name          = module.resource_group.name
  container_app_environment_id = module.container_app_environment.id
  revision_mode                = var.web_revision_mode
  container_name               = "web"
  image                        = var.web_image
  cpu                          = var.web_cpu
  memory                       = var.web_memory
  target_port                  = var.web_target_port
  min_replicas                 = var.web_min_replicas
  max_replicas                 = var.web_max_replicas

  env_vars = [
    { name = "APP_PORT", value = tostring(var.web_target_port) },
    { name = "DB_HOST", value = var.db_host },
    { name = "DB_PORT", value = tostring(var.db_port) },
    { name = "DB_NAME", value = var.db_name },
    { name = "DB_USER", value = var.db_user }
  ]

  secret_env_vars = [
    { name = "DB_PASSWORD", secret_name = "db-password" },
    { name = "MYSQL_ROOT_PASSWORD", secret_name = "mysql-root-password" }
  ]

  secrets = [
    {
      name                = "db-password"
      key_vault_secret_id = var.key_vault_secret_ids["db-password"]
      identity            = "System"
    },
    {
      name                = "mysql-root-password"
      key_vault_secret_id = var.key_vault_secret_ids["mysql-root-password"]
      identity            = "System"
    }
  ]

  registry_server               = module.acr.login_server
  registry_use_managed_identity = true
  tags                          = local.tags
}

module "acr_pull_assignment" {
  source               = "../../modules/role-assignment"
  scope                = module.acr.id
  role_definition_name = "AcrPull"
  principal_id         = module.web_app.principal_id
}

module "key_vault_secrets_user_assignment" {
  source               = "../../modules/role-assignment"
  scope                = module.key_vault.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = module.web_app.principal_id
}
