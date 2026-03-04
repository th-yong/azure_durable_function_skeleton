# -----------------------------------------------------------------------------
# Provider
# -----------------------------------------------------------------------------
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
    azapi = {
      source  = "Azure/azapi"
      version = "~> 2.0"
    }
  }
  required_version = ">= 1.0"
}

provider "azurerm" {
  features {}
}

provider "azapi" {}

# -----------------------------------------------------------------------------
# Modules
# -----------------------------------------------------------------------------
module "network" {
  source = "./modules/network"

  resource_group_name                    = var.resource_group_name
  location                               = var.location
  project_name                           = var.project_name
  environment                            = var.environment
  function_app_vnet_address_space        = var.function_app_vnet_address_space
  function_app_subnet_address_prefix     = var.function_app_subnet_address_prefix
  private_endpoint_subnet_address_prefix = var.private_endpoint_subnet_address_prefix
}

module "storage" {
  source = "./modules/storage"

  resource_group_name = var.resource_group_name
  location            = var.location
  project_name        = var.project_name
  environment         = var.environment
}

module "monitoring" {
  source = "./modules/monitoring"

  resource_group_name = var.resource_group_name
  location            = var.location
  project_name        = var.project_name
  environment         = var.environment
}

module "search" {
  source = "./modules/search"

  resource_group_name = var.resource_group_name
  location            = var.location
  project_name        = var.project_name
  environment         = var.environment
  search_sku          = var.search_sku
}

module "key_vault" {
  source = "./modules/key_vault"

  resource_group_name                     = var.resource_group_name
  location                                = var.location
  project_name                            = var.project_name
  environment                             = var.environment
  key_vault_name                          = var.key_vault_name
  key_vault_sku_name                      = var.key_vault_sku_name
  key_vault_soft_delete_retention_days    = var.key_vault_soft_delete_retention_days
  key_vault_purge_protection_enabled      = var.key_vault_purge_protection_enabled
  key_vault_public_network_access_enabled = var.key_vault_public_network_access_enabled
  vnet_id                                 = module.network.vnet_id
  private_endpoint_subnet_id              = module.network.private_endpoint_subnet_id
  storage_connection_string               = module.storage.storage_primary_connection_string
  search_primary_key                      = module.search.search_primary_key
  create_openai                           = var.create_openai
  openai_primary_key                      = module.openai.openai_primary_key
}

module "openai" {
  source = "./modules/openai"

  create_openai                    = var.create_openai
  resource_group_name              = var.resource_group_name
  location                         = var.location
  project_name                     = var.project_name
  environment                      = var.environment
  openai_sku                       = var.openai_sku
  openai_chat_deployment_name      = var.openai_chat_deployment_name
  openai_embedding_deployment_name = var.openai_embedding_deployment_name
  openai_chat_model                = var.openai_chat_model
  openai_embedding_model           = var.openai_embedding_model
  openai_chat_model_version        = var.openai_chat_model_version
  openai_embedding_model_version   = var.openai_embedding_model_version
  openai_chat_deployment_sku       = var.openai_chat_deployment_sku
  openai_chat_scale_capacity       = var.openai_chat_scale_capacity
  openai_embedding_scale_type      = var.openai_embedding_scale_type
  openai_embedding_scale_capacity  = var.openai_embedding_scale_capacity
}

module "acr" {
  source = "./modules/acr"

  acr_name            = var.acr_name
  resource_group_name = var.resource_group_name
  location            = var.location
  acr_sku             = var.acr_sku
}

module "compute" {
  source = "./modules/compute"

  resource_group_name  = var.resource_group_name
  location             = var.location
  project_name         = var.project_name
  environment          = var.environment
  app_service_plan_sku = var.app_service_plan_sku
}

module "function_app" {
  source = "./modules/function_app"

  resource_group_name                      = var.resource_group_name
  location                                 = var.location
  project_name                             = var.project_name
  environment                              = var.environment
  service_plan_id                          = module.compute.service_plan_id
  storage_account_name                     = module.storage.storage_account_name
  storage_account_access_key               = module.storage.storage_primary_access_key
  blob_container_name                      = module.storage.blob_container_name
  search_service_name                      = module.search.search_service_name
  create_openai                            = var.create_openai
  openai_endpoint                          = module.openai.openai_endpoint
  openai_api_version                       = var.openai_api_version
  openai_chat_deployment_name              = var.openai_chat_deployment_name
  openai_embedding_deployment_name         = var.openai_embedding_deployment_name
  docker_image_name                        = var.docker_image_name
  docker_image_tag                         = var.docker_image_tag
  acr_login_server                         = module.acr.acr_login_server
  acr_id                                   = module.acr.acr_id
  key_vault_id                             = module.key_vault.key_vault_id
  azure_webjobs_storage_secret_uri         = module.key_vault.azure_webjobs_storage_secret_uri
  durable_blob_connection_secret_uri       = module.key_vault.durable_blob_connection_secret_uri
  search_credential_secret_uri             = module.key_vault.search_credential_secret_uri
  openai_credential_secret_uri             = module.key_vault.openai_credential_secret_uri
  application_insights_connection_string   = module.monitoring.application_insights_connection_string
  application_insights_instrumentation_key = module.monitoring.application_insights_instrumentation_key
  function_app_subnet_id                   = module.network.subnet_id
}

# Storage 네트워크 잠금은 Function App 생성 + VNet 통합 이후 적용
resource "azurerm_storage_account_network_rules" "storage_lockdown" {
  storage_account_id = module.storage.storage_account_id
  default_action     = "Deny"
  bypass             = ["AzureServices"]

  ip_rules = concat(
    var.storage_allowed_ip_ranges,
    var.storage_allow_app_service_cidrs,
    var.storage_allow_all_for_bootstrap ? ["20.0.0.0/8", "40.0.0.0/8", "52.0.0.0/8"] : []
  )

  virtual_network_subnet_ids = concat(var.storage_virtual_network_subnet_ids, [module.network.subnet_id])

  depends_on = [module.function_app]
}
