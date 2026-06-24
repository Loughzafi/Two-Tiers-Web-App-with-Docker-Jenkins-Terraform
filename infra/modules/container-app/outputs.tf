output "id" {
  description = "Container App ID."
  value       = azurerm_container_app.this.id
}

output "name" {
  description = "Container App name."
  value       = azurerm_container_app.this.name
}

output "fqdn" {
  description = "Container App FQDN."
  value       = azurerm_container_app.this.latest_revision_fqdn
}

output "principal_id" {
  description = "Managed identity principal ID."
  value       = azurerm_container_app.this.identity[0].principal_id
}
