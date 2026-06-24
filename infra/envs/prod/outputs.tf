output "resource_group_name" {
  description = "Resource group name for deployed infrastructure."
  value       = module.resource_group.name
}

output "acr_login_server" {
  description = "Container registry server URL."
  value       = module.acr.login_server
}

output "key_vault_name" {
  description = "Key Vault name for runtime secrets."
  value       = module.key_vault.name
}

output "key_vault_uri" {
  description = "Key Vault URI."
  value       = module.key_vault.vault_uri
}

output "container_app_fqdn" {
  description = "Public FQDN for the web container app."
  value       = module.web_app.fqdn
}
