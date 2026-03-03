output "search_service_name" {
  value = azurerm_search_service.search.name
}

output "search_primary_key" {
  value     = azurerm_search_service.search.primary_key
  sensitive = true
}
