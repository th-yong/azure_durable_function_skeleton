resource "azurerm_search_service" "search" {
  name                = "src-${var.project_name}-${var.environment}"
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = var.search_sku
}
