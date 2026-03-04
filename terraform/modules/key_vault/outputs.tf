output "key_vault_id" {
  value = azurerm_key_vault.kv.id
}

output "key_vault_name" {
  value = azurerm_key_vault.kv.name
}

output "key_vault_uri" {
  value = azurerm_key_vault.kv.vault_uri
}

output "azure_webjobs_storage_secret_uri" {
  value = "${azurerm_key_vault.kv.vault_uri}secrets/azure-webjobs-storage"
}

output "durable_blob_connection_secret_uri" {
  value = "${azurerm_key_vault.kv.vault_uri}secrets/durable-azure-blob-conn-str"
}

output "search_credential_secret_uri" {
  value = "${azurerm_key_vault.kv.vault_uri}secrets/durable-azure-search-credential"
}

output "openai_credential_secret_uri" {
  value = var.create_openai ? "${azurerm_key_vault.kv.vault_uri}secrets/durable-azure-openai-credential" : null
}
