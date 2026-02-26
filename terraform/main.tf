terraform {
  required_version = ">= 1.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
}

provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
    cognitive_account {
      purge_soft_delete_on_destroy = false
    }
  }
}

# 기존 리소스 그룹 참조 (새로 생성하지 않음)
data "azurerm_resource_group" "main" {
  name = var.resource_group_name
}

# Storage Account (Function App 및 Durable Functions 상태 저장용)
# default_action=Allow: Function App 등 모든 클라이언트 접근 가능.
# default_action=Deny: ip_rules / storage_vnet_subnet_ids만 허용 (정책 준수 시 tfvars에서 storage_network_default_action = "Deny" 설정).
resource "azurerm_storage_account" "main" {
  name                     = var.storage_account_name
  resource_group_name      = data.azurerm_resource_group.main.name
  location                 = data.azurerm_resource_group.main.location
  account_tier             = "Standard"
  account_replication_type = "LRS"

  network_rules {
    default_action              = var.storage_network_default_action
    bypass                      = ["AzureServices"]
    ip_rules                    = var.storage_allowed_ip_ranges
    virtual_network_subnet_ids  = var.storage_vnet_subnet_ids
  }

  tags = var.tags
}

# Log Analytics Workspace (Application Insights 백엔드)
resource "azurerm_log_analytics_workspace" "main" {
  name                = var.log_analytics_workspace_name
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  sku                 = "PerGB2018"
  retention_in_days   = 30

  tags = var.tags
}

# Application Insights
resource "azurerm_application_insights" "main" {
  name                = var.application_insights_name
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  workspace_id        = azurerm_log_analytics_workspace.main.id
  application_type    = "web"

  tags = var.tags
}

# Azure AI Search
resource "azurerm_search_service" "main" {
  name                = var.search_service_name
  resource_group_name = data.azurerm_resource_group.main.name
  location            = data.azurerm_resource_group.main.location
  sku                 = "basic"

  tags = var.tags
}

# Azure OpenAI
resource "azurerm_cognitive_account" "openai" {
  name                  = var.openai_account_name
  location              = data.azurerm_resource_group.main.location
  resource_group_name   = data.azurerm_resource_group.main.name
  kind                  = "OpenAI"
  sku_name              = var.openai_sku
  custom_subdomain_name = var.openai_account_name

  tags = var.tags
}

resource "azurerm_cognitive_deployment" "embedding" {
  name                 = var.openai_embedding_deployment
  cognitive_account_id = azurerm_cognitive_account.openai.id

  model {
    format  = "OpenAI"
    name    = var.openai_embedding_model
    version = "1"
  }

  scale {
    type     = "Standard"
    capacity = 120
  }
}

resource "azurerm_cognitive_deployment" "chat" {
  name                 = var.openai_chat_deployment
  cognitive_account_id = azurerm_cognitive_account.openai.id

  model {
    format  = "OpenAI"
    name    = var.openai_chat_model
    version = var.openai_chat_model_version
  }

  scale {
    type     = "GlobalStandard"
    capacity = 150
  }

  depends_on = [azurerm_cognitive_deployment.embedding]
}

# Function App용 Managed Identity
resource "azurerm_user_assigned_identity" "function_app" {
  name                = "${var.function_app_name}-identity"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name

  tags = var.tags
}

# Azure Container Registry (Docker 이미지 저장)
resource "azurerm_container_registry" "main" {
  name                = var.acr_name
  resource_group_name = data.azurerm_resource_group.main.name
  location            = data.azurerm_resource_group.main.location
  sku                 = "Basic"
  admin_enabled       = false

  tags = var.tags
}

# Function App Managed Identity에 ACR AcrPull 부여 (비밀 없이 이미지 풀)
resource "azurerm_role_assignment" "function_app_acr_pull" {
  scope                = azurerm_container_registry.main.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_user_assigned_identity.function_app.principal_id
}

# App Service Plan (커스텀 컨테이너는 Consumption 미지원 → Elastic Premium)
resource "azurerm_service_plan" "main" {
  name                = var.app_service_plan_name
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  os_type             = "Linux"
  sku_name            = "EP1" # Elastic Premium (컨테이너 지원)

  tags = var.tags
}

# Function App (ACR Docker 이미지로 배포, Managed Identity로 ACR 풀)
resource "azurerm_linux_function_app" "main" {
  name                = var.function_app_name
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  service_plan_id     = azurerm_service_plan.main.id

  storage_account_name       = azurerm_storage_account.main.name
  storage_account_access_key = azurerm_storage_account.main.primary_access_key

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.function_app.id]
  }

  site_config {
    application_insights_connection_string = azurerm_application_insights.main.connection_string
    application_insights_key               = azurerm_application_insights.main.instrumentation_key

    # ACR 풀에 Managed Identity 사용
    container_registry_use_managed_identity       = true
    container_registry_managed_identity_client_id = azurerm_user_assigned_identity.function_app.client_id

    # Elastic Premium(EP1): Always Ready 최소 인스턴스 1 필요 (0이면 400 Bad Request)
    elastic_instance_minimum = 1

    always_on = false

    # CORS: 모든 오리진 허용 (필요 시 변수로 제한)
    cors {
      allowed_origins     = ["*"]
      support_credentials = false
    }
  }

  app_settings = {
    "FUNCTIONS_WORKER_RUNTIME"                 = "python"
    "AzureWebJobsStorage"                      = azurerm_storage_account.main.primary_connection_string
    "APPLICATIONINSIGHTS_CONNECTION_STRING"    = azurerm_application_insights.main.connection_string
    "DOCKER_REGISTRY_SERVER_URL"               = "https://${azurerm_container_registry.main.login_server}"
    "DOCKER_CUSTOM_IMAGE_NAME"                 = "${azurerm_container_registry.main.login_server}/${var.docker_image_name}:${var.docker_image_tag}"
    # Blob Storage
    "DURABLE_AZURE_BLOB_CONN_STR"             = azurerm_storage_account.main.primary_connection_string
    "DURABLE_AZURE_BLOB_CONT_NAME"            = "documents"
    # Azure AI Search
    "DURABLE_AZURE_SEARCH_ENDPOINT"            = "https://${azurerm_search_service.main.name}.search.windows.net"
    "DURABLE_AZURE_SEARCH_CREDENTIAL"         = azurerm_search_service.main.primary_key
    # Azure OpenAI
    "DURABLE_AZURE_OPENAI_ENDPOINT"             = azurerm_cognitive_account.openai.endpoint
    "DURABLE_AZURE_OPENAI_CREDENTIAL"           = azurerm_cognitive_account.openai.primary_access_key
    "DURABLE_AZURE_OPENAI_API_VERSION"          = var.openai_api_version
    "DURABLE_AZURE_OPENAI_EMBEDDING_DEPLOYMENT" = azurerm_cognitive_deployment.embedding.name
    "DURABLE_AZURE_OPENAI_DEPLOYMENT"           = azurerm_cognitive_deployment.chat.name
  }

  tags = var.tags
}

# 현재 Azure 클라이언트 설정 (tenant_id 등)
data "azurerm_client_config" "current" {}
