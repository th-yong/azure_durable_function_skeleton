output "resource_group_name" {
  description = "Resource Group 이름"
  value       = data.azurerm_resource_group.main.name
}

output "resource_group_location" {
  description = "Resource Group 위치"
  value       = data.azurerm_resource_group.main.location
}

output "storage_account_name" {
  description = "Storage Account 이름"
  value       = azurerm_storage_account.main.name
}

output "storage_account_connection_string" {
  description = "Storage Account 연결 문자열"
  value       = azurerm_storage_account.main.primary_connection_string
  sensitive   = true
}

output "function_app_name" {
  description = "Function App 이름"
  value       = azurerm_linux_function_app.main.name
}

output "function_app_default_hostname" {
  description = "Function App 기본 호스트명"
  value       = azurerm_linux_function_app.main.default_hostname
}

output "function_app_url" {
  description = "Function App URL"
  value       = "https://${azurerm_linux_function_app.main.default_hostname}"
}

# Storage 방화벽 정책 준수: default_action=Deny일 때 terraform output 후 tfvars의 storage_allowed_ip_ranges에 복사
output "function_app_outbound_ip_list" {
  description = "Function App 아웃바운드 IP 목록 (Storage 허용용). terraform.tfvars의 storage_allowed_ip_ranges에 넣으세요."
  value       = azurerm_linux_function_app.main.possible_outbound_ip_address_list
}

output "application_insights_name" {
  description = "Application Insights 이름"
  value       = azurerm_application_insights.main.name
}

output "application_insights_connection_string" {
  description = "Application Insights 연결 문자열"
  value       = azurerm_application_insights.main.connection_string
  sensitive   = true
}

output "application_insights_instrumentation_key" {
  description = "Application Insights Instrumentation Key"
  value       = azurerm_application_insights.main.instrumentation_key
  sensitive   = true
}

output "search_service_name" {
  description = "Azure AI Search 서비스 이름"
  value       = azurerm_search_service.main.name
}

output "search_endpoint" {
  description = "Azure AI Search 엔드포인트"
  value       = "https://${azurerm_search_service.main.name}.search.windows.net"
}

output "search_admin_key" {
  description = "Azure AI Search 관리자 키"
  value       = azurerm_search_service.main.primary_key
  sensitive   = true
}

output "openai_endpoint" {
  description = "Azure OpenAI 엔드포인트"
  value       = azurerm_cognitive_account.openai.endpoint
}

output "openai_primary_key" {
  description = "Azure OpenAI 기본 키"
  value       = azurerm_cognitive_account.openai.primary_access_key
  sensitive   = true
}

output "openai_api_version" {
  description = "Azure OpenAI API 버전"
  value       = var.openai_api_version
}

output "openai_embedding_deployment_name" {
  description = "Azure OpenAI 임베딩 배포 이름"
  value       = azurerm_cognitive_deployment.embedding.name
}

output "openai_chat_deployment_name" {
  description = "Azure OpenAI 채팅 배포 이름"
  value       = azurerm_cognitive_deployment.chat.name
}

output "managed_identity_principal_id" {
  description = "Function App Managed Identity Principal ID"
  value       = azurerm_user_assigned_identity.function_app.principal_id
}

output "managed_identity_client_id" {
  description = "Function App Managed Identity Client ID"
  value       = azurerm_user_assigned_identity.function_app.client_id
}

output "acr_name" {
  description = "Azure Container Registry 이름"
  value       = azurerm_container_registry.main.name
}

output "acr_login_server" {
  description = "ACR 로그인 서버 (docker push 시 사용)"
  value       = azurerm_container_registry.main.login_server
}

output "docker_image_full" {
  description = "배포에 사용되는 전체 Docker 이미지 주소"
  value       = "${azurerm_container_registry.main.login_server}/${var.docker_image_name}:${var.docker_image_tag}"
}
