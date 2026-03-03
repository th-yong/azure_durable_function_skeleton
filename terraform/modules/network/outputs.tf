output "subnet_id" {
  value = azurerm_subnet.func_integration.id
}

output "vnet_name" {
  value = azurerm_virtual_network.vnet.name
}
