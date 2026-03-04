resource "azurerm_linux_function_app" "func" {
  name                       = "func-${var.project_name}-${var.environment}"
  resource_group_name        = var.resource_group_name
  location                   = var.location
  service_plan_id            = var.service_plan_id
  storage_account_name       = var.storage_account_name
  storage_account_access_key = var.storage_account_access_key
  virtual_network_subnet_id  = var.function_app_subnet_id

  identity {
    type = "SystemAssigned"
  }

  site_config {
    container_registry_use_managed_identity = true

    application_stack {
      docker {
        registry_url = "https://${var.acr_login_server}"
        image_name   = var.docker_image_name
        image_tag    = var.docker_image_tag
      }
    }

    application_insights_connection_string = var.application_insights_connection_string
    application_insights_key               = var.application_insights_instrumentation_key
    ftps_state                             = "Disabled"
    minimum_tls_version                    = "1.2"
    vnet_route_all_enabled                 = true
  }

  app_settings = merge(
    {
      "AzureWebJobsStorage"                 = "@Microsoft.KeyVault(SecretUri=${var.azure_webjobs_storage_secret_uri})"
      "AzureWebJobsDataStorage"             = "@Microsoft.KeyVault(SecretUri=${var.azure_webjobs_storage_secret_uri})"
      "FUNCTIONS_WORKER_RUNTIME"            = "python"
      "PYTHON_ISOLATE_WORKER_DEPENDENCIES"  = "1"
      "DURABLE_AZURE_BLOB_CONN_STR"         = "@Microsoft.KeyVault(SecretUri=${var.durable_blob_connection_secret_uri})"
      "DURABLE_AZURE_BLOB_CONT_NAME"        = var.blob_container_name
      "DURABLE_AZURE_SEARCH_ENDPOINT"       = "https://${var.search_service_name}.search.windows.net"
      "DURABLE_AZURE_SEARCH_CREDENTIAL"     = "@Microsoft.KeyVault(SecretUri=${var.search_credential_secret_uri})"
      "WEBSITES_ENABLE_APP_SERVICE_STORAGE" = "false"
      "DOCKER_REGISTRY_SERVER_URL"          = "https://${var.acr_login_server}"
    },
    var.create_openai ? {
      "DURABLE_AZURE_OPENAI_ENDPOINT"             = var.openai_endpoint
      "DURABLE_AZURE_OPENAI_CREDENTIAL"           = "@Microsoft.KeyVault(SecretUri=${var.openai_credential_secret_uri})"
      "DURABLE_AZURE_OPENAI_API_VERSION"          = var.openai_api_version
      "DURABLE_AZURE_OPENAI_DEPLOYMENT"           = var.openai_chat_deployment_name
      "DURABLE_AZURE_OPENAI_EMBEDDING_DEPLOYMENT" = var.openai_embedding_deployment_name
    } : {}
  )

  lifecycle {
    ignore_changes = [
      app_settings["DOCKER_REGISTRY_SERVER_USERNAME"],
      app_settings["DOCKER_REGISTRY_SERVER_PASSWORD"],
      storage_account_name,
      storage_account_access_key,
      storage_key_vault_secret_id,
      site_config[0].application_stack[0].docker[0].image_name,
      site_config[0].application_stack[0].docker[0].image_tag,
    ]
  }
}

resource "azurerm_role_assignment" "acr_pull" {
  scope                = var.acr_id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_linux_function_app.func.identity[0].principal_id
}

resource "azurerm_key_vault_access_policy" "func_secret_reader" {
  key_vault_id = var.key_vault_id
  tenant_id    = azurerm_linux_function_app.func.identity[0].tenant_id
  object_id    = azurerm_linux_function_app.func.identity[0].principal_id

  secret_permissions = ["Get", "List"]
}
