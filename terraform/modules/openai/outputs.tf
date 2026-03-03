output "openai_endpoint" {
  value = var.create_openai ? azurerm_cognitive_account.openai[0].endpoint : null
}

output "openai_primary_key" {
  value     = var.create_openai ? azurerm_cognitive_account.openai[0].primary_access_key : null
  sensitive = true
}
