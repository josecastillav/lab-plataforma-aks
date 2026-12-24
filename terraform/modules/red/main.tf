resource "azurerm_virtual_network" "esta" {
  name                = "vnet-${var.nombre}"
  resource_group_name = var.resource_group_name
  location            = var.location
  address_space       = ["10.20.0.0/16"]
  tags                = var.tags
}

resource "azurerm_subnet" "nodos" {
  name                 = "snet-nodos"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.esta.name
  address_prefixes     = ["10.20.1.0/24"]
}

# Las reglas van dentro del NSG a propósito: así "terraform plan" muestra
# cualquier regla que alguien agregue a mano en el portal.
resource "azurerm_network_security_group" "nodos" {
  name                = "nsg-nodos"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags

  security_rule {
    name                       = "permitir-http-desde-mi-ip"
    priority                   = 200
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    source_address_prefix      = "${var.mi_ip}/32"
    destination_port_range     = "80"
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "nodos" {
  subnet_id                 = azurerm_subnet.nodos.id
  network_security_group_id = azurerm_network_security_group.nodos.id
}
