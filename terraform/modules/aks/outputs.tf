output "nombre" {
  value = azurerm_kubernetes_cluster.este.name
}

output "oidc_issuer_url" {
  value = azurerm_kubernetes_cluster.este.oidc_issuer_url
}

output "kubelet_object_id" {
  value = one(azurerm_kubernetes_cluster.este.kubelet_identity[*].object_id)
}

output "tenant_id" {
  value = data.azurerm_client_config.actual.tenant_id
}
