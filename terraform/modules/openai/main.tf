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

resource "azurerm_cognitive_account" "openai" {
  count               = var.create_openai ? 1 : 0
  name                = "oai-${var.project_name}-${var.environment}"
  resource_group_name = var.resource_group_name
  location            = var.location
  kind                = "OpenAI"
  sku_name            = var.openai_sku
}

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
