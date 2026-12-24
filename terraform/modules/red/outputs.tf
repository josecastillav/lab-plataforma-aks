output "subnet_nodos_id" {
  # Se lee desde la asociación para que el clúster espere a que el NSG esté puesto.
  value = azurerm_subnet_network_security_group_association.nodos.subnet_id
}
