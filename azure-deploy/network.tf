resource "azurerm_private_dns_zone" "internal" {
  name                = "demo.internal"
  resource_group_name = data.azurerm_resource_group.main.name
  tags                = data.azurerm_resource_group.main.tags
}

resource "azurerm_virtual_network" "demo" {
  name                = "vnet-demo"
  address_space       = ["10.1.0.0/16"]
  location            = var.location
  resource_group_name = data.azurerm_resource_group.main.name
  tags                = data.azurerm_resource_group.main.tags
}

resource "azurerm_subnet" "demo" {
  name                 = "snet-demo"
  resource_group_name  = data.azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.demo.name
  address_prefixes     = ["10.1.1.0/24"]
}
