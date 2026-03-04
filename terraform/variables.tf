# -----------------------------------------------------------------------------
# 공통
# -----------------------------------------------------------------------------
variable "resource_group_name" {
  description = "기존 리소스 그룹 이름 (Terraform은 생성하지 않고 이 RG에 리소스만 배포)"
  type        = string
  default     = "toolcalling-finetunn-a89a8649-272-rg001"
}

variable "environment" {
  description = "환경 이름 (예: dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "location" {
  description = "Azure 리소스 배포 지역"
  type        = string
  default     = "koreacentral"
}

variable "project_name" {
  description = "프로젝트/서비스 이름 (리소스 이름 접두사)"
  type        = string
  default     = "durable-fn"
}

# -----------------------------------------------------------------------------
# Key Vault (Function App 환경변수 비밀 참조)
# -----------------------------------------------------------------------------
variable "key_vault_name" {
  description = "Key Vault 이름. null 이면 kv-<project>-<env> 형식으로 자동 생성"
  type        = string
  default     = null
}

variable "key_vault_sku_name" {
  description = "Key Vault SKU (standard, premium)"
  type        = string
  default     = "standard"
}

variable "key_vault_soft_delete_retention_days" {
  description = "Key Vault soft-delete 보관 일수"
  type        = number
  default     = 7
}

variable "key_vault_purge_protection_enabled" {
  description = "Key Vault purge protection 활성화 여부"
  type        = bool
  default     = true
}

variable "key_vault_public_network_access_enabled" {
  description = "Key Vault public network access 허용 여부"
  type        = bool
  default     = false
}

# -----------------------------------------------------------------------------
# Storage (네트워크 제한 - 구독 정책 준수)
# -----------------------------------------------------------------------------
variable "storage_allowed_ip_ranges" {
  description = "Storage 접근 허용 IP 대역 (CIDR). 구독 정책상 '선택된 네트워크' 필수 시 설정. 예: [\"1.2.3.4/32\"]"
  type        = list(string)
  default     = []
}

variable "storage_virtual_network_subnet_ids" {
  description = "Storage 접근 허용 VNet 서브넷 ID 목록. storage_allowed_ip_ranges 와 둘 중 하나 이상 설정 권장."
  type        = list(string)
  default     = []
}

variable "storage_allow_app_service_cidrs" {
  description = "Function App(App Service) 플랫폼이 Storage 파일 공유 생성 시 사용하는 IP 대역. VNet 통합 사용 시에는 서브넷으로 허용하므로 생략 가능."
  type        = list(string)
  default     = []
}

variable "storage_allow_all_for_bootstrap" {
  description = "true 면 Storage에 Azure 광역 IP 대역(20/40/52.0.0.0/8) 추가. Function App 최초 생성 403 완화용. 생성 후 false 로 바꾸고 apply 하면 해당 대역 제거."
  type        = bool
  default     = false
}

# -----------------------------------------------------------------------------
# VNet (Function App 통합 → Storage 접근 허용)
# -----------------------------------------------------------------------------
variable "function_app_vnet_address_space" {
  description = "Function App VNet 통합용 VNet 주소 공간"
  type        = string
  default     = "10.0.1.0/24"
}

variable "function_app_subnet_address_prefix" {
  description = "Function App VNet 통합용 서브넷 (최소 /26, Elastic Premium 요구사항)"
  type        = string
  default     = "10.0.1.0/26"
}

variable "private_endpoint_subnet_address_prefix" {
  description = "Private Endpoint 전용 서브넷 주소 대역"
  type        = string
  default     = "10.0.1.64/27"
}

# -----------------------------------------------------------------------------
# ACR & Docker
# -----------------------------------------------------------------------------
variable "acr_name" {
  description = "Azure Container Registry 이름 (전역 고유, 5-50자 영숫자)"
  type        = string
}

variable "acr_sku" {
  description = "ACR SKU (Basic, Standard, Premium)"
  type        = string
  default     = "Basic"
}

variable "docker_image_name" {
  description = "Docker 이미지 리포지토리 이름"
  type        = string
  default     = "durable-functions-skeleton"
}

variable "docker_image_tag" {
  description = "Docker 이미지 태그"
  type        = string
  default     = "latest"
}

# -----------------------------------------------------------------------------
# Function App (Elastic Premium)
# -----------------------------------------------------------------------------
variable "app_service_plan_sku" {
  description = "App Service Plan SKU (Docker 사용 시 Elastic Premium 권장: EP1)"
  type        = string
  default     = "EP1"
}

variable "search_sku" {
  description = "Azure AI Search SKU (basic, standard, standard2 등)"
  type        = string
  default     = "basic"
}

# -----------------------------------------------------------------------------
# Azure OpenAI (선택)
# -----------------------------------------------------------------------------
variable "create_openai" {
  description = "Azure OpenAI 리소스 생성 여부"
  type        = bool
  default     = false
}

variable "openai_sku" {
  description = "Azure OpenAI/Cognitive Services SKU"
  type        = string
  default     = "S0"
}

variable "openai_chat_deployment_name" {
  description = "Azure OpenAI 채팅 모델 배포 이름 (create_openai 시 배포 생성 시 사용)"
  type        = string
  default     = "gpt-35-turbo"
}

variable "openai_embedding_deployment_name" {
  description = "Azure OpenAI 임베딩 모델 배포 이름 (create_openai 시 배포 생성 시 사용)"
  type        = string
  default     = "text-embedding-ada-002"
}

variable "openai_chat_model" {
  description = "채팅용 모델 이름 (예: gpt-35-turbo, gpt-4)"
  type        = string
  default     = "gpt-35-turbo"
}

variable "openai_embedding_model" {
  description = "임베딩용 모델 이름 (예: text-embedding-3-large)"
  type        = string
  default     = "text-embedding-3-large"
}

variable "openai_chat_model_version" {
  description = "채팅 모델 버전 (Azure OpenAI 배포용, 예: gpt-4o = 2024-05-13)"
  type        = string
  default     = "2024-05-13"
}

variable "openai_embedding_model_version" {
  description = "임베딩 모델 버전 (Azure OpenAI 배포용, 예: text-embedding-3-large = 1)"
  type        = string
  default     = "1"
}

variable "openai_chat_deployment_sku" {
  description = "채팅 배포 SKU (API 2024-10-01). GlobalStandard = pay-per-token 전 리전, koreacentral 포함"
  type        = string
  default     = "GlobalStandard"
}

variable "openai_chat_scale_capacity" {
  description = "채팅 배포 capacity"
  type        = number
  default     = 10
}

variable "openai_embedding_scale_type" {
  description = "임베딩 배포 scale type"
  type        = string
  default     = "Standard"
}

variable "openai_embedding_scale_capacity" {
  description = "임베딩 배포 scale capacity"
  type        = number
  default     = 10
}

variable "openai_api_version" {
  description = "Azure OpenAI API 버전 (클라이언트 호출용, 예: 2024-12-01-preview)"
  type        = string
  default     = "2024-12-01-preview"
}
