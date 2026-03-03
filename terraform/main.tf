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
# 기존 리소스 그룹 사용 (생성하지 않음)
# -----------------------------------------------------------------------------
# 리소스는 var.resource_group_name, var.location 으로 기존 RG에 배포됩니다.

# -----------------------------------------------------------------------------
# VNet + 서브넷 (Function App VNet 통합 → Storage 403 방지)
# -----------------------------------------------------------------------------
resource "azurerm_virtual_network" "vnet" {
  name                = "vnet-${var.project_name}-${var.environment}"
  resource_group_name = var.resource_group_name
  location            = var.location
  address_space       = [var.function_app_vnet_address_space]
}

resource "azurerm_subnet" "func_integration" {
  name                 = "snet-func-integration"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = [var.function_app_subnet_address_prefix]
  service_endpoints    = ["Microsoft.Storage"]

  delegation {
    name = "Microsoft.Web.serverFarms"
    service_delegation {
      name    = "Microsoft.Web/serverFarms"
      actions = ["Microsoft.Network/virtualNetworks/subnets/action"]
    }
  }
}

# -----------------------------------------------------------------------------
# Storage Account (Durable Functions + Blob)
# -----------------------------------------------------------------------------
resource "azurerm_storage_account" "storage" {
  name                     = replace("st${var.project_name}${var.environment}", "-", "")
  resource_group_name      = var.resource_group_name
  location                 = var.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  min_tls_version          = "TLS1_2"
}

resource "azurerm_storage_container" "blob" {
  name                  = "documents"
  storage_account_name  = azurerm_storage_account.storage.name
  container_access_type = "private"
}

# -----------------------------------------------------------------------------
# Application Insights
# -----------------------------------------------------------------------------
resource "azurerm_log_analytics_workspace" "law" {
  name                = "law-${var.project_name}-${var.environment}"
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = "PerGB2018"
  retention_in_days   = 30
}

resource "azurerm_application_insights" "appinsights" {
  name                = "appi-${var.project_name}-${var.environment}"
  resource_group_name = var.resource_group_name
  location            = var.location
  workspace_id        = azurerm_log_analytics_workspace.law.id
  application_type    = "other"
}

# -----------------------------------------------------------------------------
# Azure AI Search (항상 생성)
# -----------------------------------------------------------------------------
resource "azurerm_search_service" "search" {
  name                = "src-${var.project_name}-${var.environment}"
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = var.search_sku
}

# -----------------------------------------------------------------------------
# Azure OpenAI (선택)
# -----------------------------------------------------------------------------
resource "azurerm_cognitive_account" "openai" {
  count               = var.create_openai ? 1 : 0
  name                = "oai-${var.project_name}-${var.environment}"
  resource_group_name = var.resource_group_name
  location            = var.location
  kind                = "OpenAI"
  sku_name            = var.openai_sku
}

# 채팅 배포: API 2024-10-01 + GlobalStandard SKU 사용 (koreacentral 등 전 리전 지원)
resource "azapi_resource" "openai_chat" {
  count     = var.create_openai ? 1 : 0
  type      = "Microsoft.CognitiveServices/accounts/deployments@2024-10-01"
  parent_id = azurerm_cognitive_account.openai[0].id
  name      = var.openai_chat_deployment_name
  body = {
    sku = {
      name     = var.openai_chat_deployment_sku
      capacity = var.openai_chat_scale_capacity
    }
    properties = {
      model = {
        format  = "OpenAI"
        name    = var.openai_chat_model
        version = var.openai_chat_model_version
      }
    }
  }
}

resource "azurerm_cognitive_deployment" "openai_embedding" {
  count                = var.create_openai ? 1 : 0
  name                 = var.openai_embedding_deployment_name
  cognitive_account_id = azurerm_cognitive_account.openai[0].id
  model {
    format  = "OpenAI"
    name    = var.openai_embedding_model
    version = var.openai_embedding_model_version
  }
  scale {
    type     = var.openai_embedding_scale_type
    capacity = var.openai_embedding_scale_capacity
  }
}

# -----------------------------------------------------------------------------
# Azure Container Registry
# -----------------------------------------------------------------------------
resource "azurerm_container_registry" "acr" {
  name                = var.acr_name
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = var.acr_sku
  admin_enabled       = false
}

# -----------------------------------------------------------------------------
# App Service Plan (Elastic Premium - Docker 지원)
# -----------------------------------------------------------------------------
resource "azurerm_service_plan" "plan" {
  name                = "asp-${var.project_name}-${var.environment}"
  resource_group_name = var.resource_group_name
  location            = var.location
  os_type             = "Linux"
  sku_name            = var.app_service_plan_sku
}

# -----------------------------------------------------------------------------
# Function App (Linux, Docker)
# -----------------------------------------------------------------------------
resource "azurerm_linux_function_app" "func" {
  name                       = "func-${var.project_name}-${var.environment}"
  resource_group_name        = var.resource_group_name
  location                   = var.location
  service_plan_id            = azurerm_service_plan.plan.id
  storage_account_name       = azurerm_storage_account.storage.name
  storage_account_access_key = azurerm_storage_account.storage.primary_access_key

  identity {
    type = "SystemAssigned"
  }

  site_config {
    container_registry_use_managed_identity = true

    application_stack {
      docker {
        registry_url = "https://${azurerm_container_registry.acr.login_server}"
        image_name   = var.docker_image_name
        image_tag    = var.docker_image_tag
      }
    }
    application_insights_connection_string = azurerm_application_insights.appinsights.connection_string
    application_insights_key               = azurerm_application_insights.appinsights.instrumentation_key
    ftps_state                             = "Disabled"
    minimum_tls_version                    = "1.2"
  }

  app_settings = merge(
    {
      "AzureWebJobsStorage"                 = azurerm_storage_account.storage.primary_connection_string
      "AzureWebJobsDataStorage"             = azurerm_storage_account.storage.primary_connection_string
      "FUNCTIONS_WORKER_RUNTIME"            = "python"
      "PYTHON_ISOLATE_WORKER_DEPENDENCIES"  = "1"
      "DURABLE_AZURE_BLOB_CONN_STR"         = azurerm_storage_account.storage.primary_connection_string
      "DURABLE_AZURE_BLOB_CONT_NAME"        = azurerm_storage_container.blob.name
      "DURABLE_AZURE_SEARCH_ENDPOINT"       = "https://${azurerm_search_service.search.name}.search.windows.net"
      "DURABLE_AZURE_SEARCH_CREDENTIAL"     = azurerm_search_service.search.primary_key
      "WEBSITES_ENABLE_APP_SERVICE_STORAGE" = "false"
      "DOCKER_REGISTRY_SERVER_URL"          = "https://${azurerm_container_registry.acr.login_server}"
    },
    var.create_openai ? {
      "DURABLE_AZURE_OPENAI_ENDPOINT"             = azurerm_cognitive_account.openai[0].endpoint
      "DURABLE_AZURE_OPENAI_CREDENTIAL"           = azurerm_cognitive_account.openai[0].primary_access_key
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

# Function App VNet 통합 (아웃바운드가 서브넷으로 나가 Storage 접근 허용)
resource "azurerm_app_service_virtual_network_swift_connection" "func_vnet" {
  app_service_id = azurerm_linux_function_app.func.id
  subnet_id      = azurerm_subnet.func_integration.id
}

# Storage 네트워크 잠금은 Function App 생성 + VNet 통합 이후 적용
# (초기 생성 시 Azure Files share 생성 403 방지)
resource "azurerm_storage_account_network_rules" "storage_lockdown" {
  storage_account_id = azurerm_storage_account.storage.id
  default_action     = "Deny"
  bypass             = ["AzureServices"]

  ip_rules = concat(
    var.storage_allowed_ip_ranges,
    var.storage_allow_app_service_cidrs,
    var.storage_allow_all_for_bootstrap ? ["20.0.0.0/8", "40.0.0.0/8", "52.0.0.0/8"] : []
  )
  virtual_network_subnet_ids = concat(var.storage_virtual_network_subnet_ids, [azurerm_subnet.func_integration.id])

  depends_on = [
    azurerm_app_service_virtual_network_swift_connection.func_vnet
  ]
}

# ACR Pull을 Function App Managed Identity에 부여
resource "azurerm_role_assignment" "acr_pull" {
  scope                = azurerm_container_registry.acr.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_linux_function_app.func.identity[0].principal_id
}

# -----------------------------------------------------------------------------
# Azure OpenAI / Search 연결 (선택 리소스 생성 시 App Settings에 주입)
# -----------------------------------------------------------------------------
# OpenAI·Search는 선택 리소스이므로 출력만 하고, 배포 스크립트/로컬에서
# terraform output으로 주입하거나, 필요 시 여기서 동적 app_settings 추가 가능
# (동적 블록은 복잡하므로 outputs + run-docker-local.sh / 수동 설정 활용)
