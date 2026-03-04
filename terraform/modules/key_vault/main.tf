terraform {
  required_providers {
    azapi = {
      source = "Azure/azapi"
    }
    azurerm = {
      source = "hashicorp/azurerm"
    }
  }
}

data "azurerm_client_config" "current" {}

locals {
  key_vault_name = coalesce(var.key_vault_name, substr(replace("kv-${var.project_name}-${var.environment}", "_", "-"), 0, 24))
}

resource "azurerm_key_vault" "kv" {
  name                          = local.key_vault_name
  location                      = var.location
  resource_group_name           = var.resource_group_name
  tenant_id                     = data.azurerm_client_config.current.tenant_id
  sku_name                      = var.key_vault_sku_name
  soft_delete_retention_days    = var.key_vault_soft_delete_retention_days
  purge_protection_enabled      = var.key_vault_purge_protection_enabled
  enabled_for_disk_encryption   = false
  public_network_access_enabled = var.key_vault_public_network_access_enabled
}

resource "azurerm_key_vault_access_policy" "terraform_executor" {
  key_vault_id = azurerm_key_vault.kv.id
  tenant_id    = data.azurerm_client_config.current.tenant_id
  object_id    = data.azurerm_client_config.current.object_id

  secret_permissions = [
    "Get",
    "Set",
    "Delete",
    "List",
    "Purge",
    "Recover",
  ]
}

resource "azurerm_private_dns_zone" "key_vault" {
  name                = "privatelink.vaultcore.azure.net"
  resource_group_name = var.resource_group_name
}

resource "azurerm_private_dns_zone_virtual_network_link" "key_vault" {
  name                  = "link-${var.project_name}-${var.environment}"
  resource_group_name   = var.resource_group_name
  private_dns_zone_name = azurerm_private_dns_zone.key_vault.name
  virtual_network_id    = var.vnet_id
}

resource "azurerm_private_endpoint" "key_vault" {
  name                = "pe-kv-${var.project_name}-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id

  private_service_connection {
    name                           = "psc-kv-${var.project_name}-${var.environment}"
    private_connection_resource_id = azurerm_key_vault.kv.id
    subresource_names              = ["vault"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [azurerm_private_dns_zone.key_vault.id]
  }
}

resource "azapi_resource" "azure_webjobs_storage_secret" {
  type      = "Microsoft.KeyVault/vaults/secrets@2023-07-01"
  name      = "azure-webjobs-storage"
  parent_id = azurerm_key_vault.kv.id
  body = {
    properties = {
      value = var.storage_connection_string
    }
  }
}

resource "azapi_resource" "durable_blob_connection_secret" {
  type      = "Microsoft.KeyVault/vaults/secrets@2023-07-01"
  name      = "durable-azure-blob-conn-str"
  parent_id = azurerm_key_vault.kv.id
  body = {
    properties = {
      value = var.storage_connection_string
    }
  }
}

resource "azapi_resource" "search_credential_secret" {
  type      = "Microsoft.KeyVault/vaults/secrets@2023-07-01"
  name      = "durable-azure-search-credential"
  parent_id = azurerm_key_vault.kv.id
  body = {
    properties = {
      value = var.search_primary_key
    }
  }
}

resource "azapi_resource" "openai_credential_secret" {
  count     = var.create_openai ? 1 : 0
  type      = "Microsoft.KeyVault/vaults/secrets@2023-07-01"
  name      = "durable-azure-openai-credential"
  parent_id = azurerm_key_vault.kv.id
  body = {
    properties = {
      value = var.openai_primary_key
    }
  }
}
