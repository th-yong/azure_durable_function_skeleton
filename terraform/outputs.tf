# -----------------------------------------------------------------------------
# 스크립트 연동 (deploy-docker.sh, run-docker-local.sh, show-logs.sh)
# -----------------------------------------------------------------------------
output "resource_group_name" {
  description = "리소스 그룹 이름"
  value       = var.resource_group_name
}

output "function_app_name" {
  description = "Function App 이름"
  value       = module.function_app.function_app_name
}

output "acr_name" {
  description = "Azure Container Registry 이름"
  value       = module.acr.acr_name
}

output "acr_login_server" {
  description = "ACR 로그인 서버 (docker push 시 사용)"
  value       = module.acr.acr_login_server
}

output "docker_image_full" {
  description = "전체 Docker 이미지 주소 (예: acr.azurecr.io/durable-functions-skeleton:latest)"
  value       = "${module.acr.acr_login_server}/${var.docker_image_name}:${var.docker_image_tag}"
}

output "storage_account_connection_string" {
  description = "Storage 계정 연결 문자열 (AzureWebJobsStorage, Blob)"
  value       = module.storage.storage_primary_connection_string
  sensitive   = true
}

output "application_insights_connection_string" {
  description = "Application Insights 연결 문자열"
  value       = module.monitoring.application_insights_connection_string
  sensitive   = true
}

output "key_vault_name" {
  description = "환경변수 비밀을 저장하는 Key Vault 이름"
  value       = module.key_vault.key_vault_name
}

output "key_vault_uri" {
  description = "Key Vault URI"
  value       = module.key_vault.key_vault_uri
}

# -----------------------------------------------------------------------------
# Azure AI Search
# -----------------------------------------------------------------------------
output "search_service_name" {
  description = "Azure AI Search 서비스 이름"
  value       = module.search.search_service_name
}

output "search_admin_key" {
  description = "Azure AI Search 관리자 키"
  value       = module.search.search_primary_key
  sensitive   = true
}

# -----------------------------------------------------------------------------
# Azure OpenAI (create_openai = true 일 때만 의미 있음)
# -----------------------------------------------------------------------------
output "openai_endpoint" {
  description = "Azure OpenAI 엔드포인트"
  value       = module.openai.openai_endpoint
}

output "openai_primary_key" {
  description = "Azure OpenAI Primary Key"
  value       = module.openai.openai_primary_key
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
  value       = "https://${module.function_app.function_app_default_hostname}"
}

output "health_url" {
  description = "헬스체크 URL"
  value       = "https://${module.function_app.function_app_default_hostname}/api/health"
}
