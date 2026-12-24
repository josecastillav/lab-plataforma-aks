output "cluster_name" {
  value = module.aks.nombre
}

output "acr_login_server" {
  value = azurerm_container_registry.lab.login_server
}

output "acr_name" {
  value = azurerm_container_registry.lab.name
}

output "key_vault_name" {
  value = azurerm_key_vault.lab.name
}

output "app_client_id" {
  description = "Client ID de la identidad que usa el pod."
  value       = azurerm_user_assigned_identity.app.client_id
}

output "tenant_id" {
  value = module.aks.tenant_id
}
