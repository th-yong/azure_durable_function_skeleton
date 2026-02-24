variable "resource_group_name" {
  description = "Azure Resource Group 이름 (기존 RG 사용)"
  type        = string
  default     = "toolcalling-finetunn-a89a8649-272-rg001"
}

variable "location" {
  description = "Azure 리소스가 생성될 지역"
  type        = string
  default     = "koreacentral"
}

variable "storage_account_name" {
  description = "Storage Account 이름 (소문자, 숫자만 가능, 3-24자)"
  type        = string
  default     = "stdurablefuncskeleton"

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.storage_account_name))
    error_message = "Storage Account 이름은 소문자와 숫자만 사용 가능하며, 3-24자여야 합니다."
  }
}

variable "storage_network_default_action" {
  description = "Storage Account 네트워크 기본 동작. 구독 정책상 대부분 Deny 필요. Deny일 때 storage_allowed_ip_ranges에 Function App 아웃바운드 IP 추가 필요."
  type        = string
  default     = "Deny"

  validation {
    condition     = contains(["Allow", "Deny"], var.storage_network_default_action)
    error_message = "storage_network_default_action는 Allow 또는 Deny여야 합니다."
  }
}

variable "storage_allowed_ip_ranges" {
  description = "Storage Account 접근 허용 IP 목록 (default_action=Deny일 때만 적용)"
  type        = list(string)
  default     = []
}

variable "storage_vnet_subnet_ids" {
  description = "Storage Account 접근 허용 VNet 서브넷 ID 목록"
  type        = list(string)
  default     = []
}

variable "function_app_name" {
  description = "Function App 이름 (소문자, 숫자, 하이픈만 가능)"
  type        = string
  default     = "func-durable-functions-skeleton"

  validation {
    condition     = can(regex("^[a-z0-9-]{1,60}$", var.function_app_name))
    error_message = "Function App 이름은 소문자, 숫자, 하이픈만 사용 가능하며, 최대 60자입니다."
  }
}

variable "app_service_plan_name" {
  description = "App Service Plan 이름"
  type        = string
  default     = "asp-durable-functions-skeleton"
}

# Docker/ACR (컨테이너 배포 시)
variable "acr_name" {
  description = "Azure Container Registry 이름 (전역 고유, 5-50자 영숫자)"
  type        = string
  default     = "acrdurablefuncskel"

  validation {
    condition     = can(regex("^[a-z0-9]{5,50}$", var.acr_name))
    error_message = "ACR 이름은 소문자·숫자만, 5-50자여야 합니다."
  }
}

variable "docker_image_name" {
  description = "ACR에 푸시할 Docker 이미지 이름 (리포지토리)"
  type        = string
  default     = "durable-functions-skeleton"
}

variable "docker_image_tag" {
  description = "Docker 이미지 태그"
  type        = string
  default     = "latest"
}

variable "application_insights_name" {
  description = "Application Insights 이름"
  type        = string
  default     = "appi-durable-functions-skeleton"
}

variable "log_analytics_workspace_name" {
  description = "Log Analytics Workspace 이름"
  type        = string
  default     = "law-durable-functions-skeleton"
}

variable "search_service_name" {
  description = "Azure AI Search 서비스 이름 (소문자, 숫자, 하이픈만, 2-60자)"
  type        = string
  default     = "search-durable-skeleton"

  validation {
    condition     = can(regex("^[a-z0-9-]{2,60}$", var.search_service_name))
    error_message = "Search 서비스 이름은 소문자, 숫자, 하이픈만 사용 가능하며, 2-60자여야 합니다."
  }
}

variable "openai_account_name" {
  description = "Azure OpenAI 계정 이름 (전역 고유)"
  type        = string
  default     = "oai-durable-skeleton"
}

variable "openai_sku" {
  description = "Azure OpenAI SKU"
  type        = string
  default     = "S0"
}

variable "openai_api_version" {
  description = "Azure OpenAI API 버전 (app_settings용)"
  type        = string
  default     = "2024-12-01-preview"
}

variable "openai_embedding_deployment" {
  description = "Azure OpenAI 임베딩 배포 이름"
  type        = string
  default     = "text-embedding-3-large"
}

variable "openai_embedding_model" {
  description = "임베딩 모델 이름"
  type        = string
  default     = "text-embedding-3-large"
}

variable "openai_chat_deployment" {
  description = "Azure OpenAI 채팅/LLM 배포 이름"
  type        = string
  default     = "gpt-4o"
}

variable "openai_chat_model" {
  description = "채팅 모델 이름"
  type        = string
  default     = "gpt-4o"
}

variable "openai_chat_model_version" {
  description = "채팅 모델 버전"
  type        = string
  default     = "2024-11-20"
}

variable "tags" {
  description = "모든 리소스에 적용할 태그"
  type        = map(string)
  default = {
    Environment = "dev"
    Project     = "durable-functions-skeleton"
    ManagedBy   = "terraform"
  }
}
