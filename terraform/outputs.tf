# -----------------------------------------------------------------------------
# 스크립트 연동 (deploy-docker.sh, run-docker-local.sh, show-logs.sh)
# -----------------------------------------------------------------------------
output "resource_group_name" {
  description = "리소스 그룹 이름"
  value       = var.resource_group_name
}

output "function_app_name" {
  description = "Function App 이름"
  value       = azurerm_linux_function_app.func.name
}

output "acr_name" {
  description = "Azure Container Registry 이름"
  value       = azurerm_container_registry.acr.name
}

output "acr_login_server" {
  description = "ACR 로그인 서버 (docker push 시 사용)"
  value       = azurerm_container_registry.acr.login_server
}

output "docker_image_full" {
  description = "전체 Docker 이미지 주소 (예: acr.azurecr.io/durable-functions-skeleton:latest)"
  value       = "${azurerm_container_registry.acr.login_server}/${var.docker_image_name}:${var.docker_image_tag}"
}

output "storage_account_connection_string" {
  description = "Storage 계정 연결 문자열 (AzureWebJobsStorage, Blob)"
  value       = azurerm_storage_account.storage.primary_connection_string
  sensitive   = true
}

output "application_insights_connection_string" {
  description = "Application Insights 연결 문자열"
  value       = azurerm_application_insights.appinsights.connection_string
  sensitive   = true
}

# -----------------------------------------------------------------------------
# Azure AI Search
# -----------------------------------------------------------------------------
output "search_service_name" {
  description = "Azure AI Search 서비스 이름"
  value       = azurerm_search_service.search.name
}

output "search_admin_key" {
  description = "Azure AI Search 관리자 키"
  value       = azurerm_search_service.search.primary_key
  sensitive   = true
}

# -----------------------------------------------------------------------------
# Azure OpenAI (create_openai = true 일 때만 의미 있음)
# -----------------------------------------------------------------------------
output "openai_endpoint" {
  description = "Azure OpenAI 엔드포인트"
  value       = var.create_openai ? azurerm_cognitive_account.openai[0].endpoint : null
}

output "openai_primary_key" {
  description = "Azure OpenAI Primary Key"
  value       = var.create_openai ? azurerm_cognitive_account.openai[0].primary_access_key : null
  sensitive   = true
}

output "openai_api_version" {
  description = "Azure OpenAI API 버전"
  value       = var.openai_api_version
}

output "openai_chat_deployment_name" {
  description = "채팅 모델 배포 이름"
  value       = var.openai_chat_deployment_name
}

output "openai_embedding_deployment_name" {
  description = "임베딩 모델 배포 이름"
  value       = var.openai_embedding_deployment_name
}

# -----------------------------------------------------------------------------
# 기타
# -----------------------------------------------------------------------------
output "function_app_url" {
  description = "Function App 기본 URL"
  value       = "https://${azurerm_linux_function_app.func.default_hostname}"
}

output "health_url" {
  description = "헬스체크 URL"
  value       = "https://${azurerm_linux_function_app.func.default_hostname}/api/health"
}
