resource "azurerm_linux_function_app" "func" {
  name                       = "func-${var.project_name}-${var.environment}"
  resource_group_name        = var.resource_group_name
  location                   = var.location
  service_plan_id            = var.service_plan_id
  storage_account_name       = var.storage_account_name
  storage_account_access_key = var.storage_account_access_key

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
  }

  app_settings = merge(
    {
      "AzureWebJobsStorage"                 = var.storage_primary_connection_string
      "AzureWebJobsDataStorage"             = var.storage_primary_connection_string
      "FUNCTIONS_WORKER_RUNTIME"            = "python"
      "PYTHON_ISOLATE_WORKER_DEPENDENCIES"  = "1"
      "DURABLE_AZURE_BLOB_CONN_STR"         = var.storage_primary_connection_string
      "DURABLE_AZURE_BLOB_CONT_NAME"        = var.blob_container_name
      "DURABLE_AZURE_SEARCH_ENDPOINT"       = "https://${var.search_service_name}.search.windows.net"
      "DURABLE_AZURE_SEARCH_CREDENTIAL"     = var.search_primary_key
      "WEBSITES_ENABLE_APP_SERVICE_STORAGE" = "false"
      "DOCKER_REGISTRY_SERVER_URL"          = "https://${var.acr_login_server}"
    },
    var.create_openai ? {
      "DURABLE_AZURE_OPENAI_ENDPOINT"             = var.openai_endpoint
      "DURABLE_AZURE_OPENAI_CREDENTIAL"           = var.openai_primary_key
      "DURABLE_AZURE_OPENAI_API_VERSION"          = var.openai_api_version
      "DURABLE_AZURE_OPENAI_DEPLOYMENT"           = var.openai_chat_deployment_name
      "DURABLE_AZURE_OPENAI_EMBEDDING_DEPLOYMENT" = var.openai_embedding_deployment_name
    } : {}
  )

  lifecycle {
    ignore_changes = [
      app_settings["DOCKER_REGISTRY_SERVER_USERNAME"],
      app_settings["DOCKER_REGISTRY_SERVER_PASSWORD"],
      site_config[0].application_stack[0].docker[0].image_name,
      site_config[0].application_stack[0].docker[0].image_tag,
    ]
  }
}

resource "azurerm_app_service_virtual_network_swift_connection" "func_vnet" {
  app_service_id = azurerm_linux_function_app.func.id
  subnet_id      = var.function_app_subnet_id
}

resource "azurerm_role_assignment" "acr_pull" {
  scope                = var.acr_id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_linux_function_app.func.identity[0].principal_id
}
