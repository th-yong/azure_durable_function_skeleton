output "function_app_name" {
  value = azurerm_linux_function_app.func.name
}

output "function_app_id" {
  value = azurerm_linux_function_app.func.id
}

output "function_app_default_hostname" {
  value = azurerm_linux_function_app.func.default_hostname
}

output "swift_connection_id" {
  value = azurerm_app_service_virtual_network_swift_connection.func_vnet.id
}
