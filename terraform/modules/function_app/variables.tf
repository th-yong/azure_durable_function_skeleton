variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "service_plan_id" {
  type = string
}

variable "storage_account_name" {
  type = string
}

variable "storage_account_access_key" {
  type      = string
  sensitive = true
}

variable "storage_primary_connection_string" {
  type      = string
  sensitive = true
}

variable "blob_container_name" {
  type = string
}

variable "search_service_name" {
  type = string
}

variable "search_primary_key" {
  type      = string
  sensitive = true
}

variable "create_openai" {
  type = bool
}

variable "openai_endpoint" {
  type    = string
  default = null
}

variable "openai_primary_key" {
  type      = string
  default   = null
  sensitive = true
}

variable "openai_api_version" {
  type = string
}

variable "openai_chat_deployment_name" {
  type = string
}

variable "openai_embedding_deployment_name" {
  type = string
}

variable "docker_image_name" {
  type = string
}

variable "docker_image_tag" {
  type = string
}

variable "acr_login_server" {
  type = string
}

variable "acr_id" {
  type = string
}

variable "application_insights_connection_string" {
  type      = string
  sensitive = true
}

variable "application_insights_instrumentation_key" {
  type      = string
  sensitive = true
}

variable "function_app_subnet_id" {
  type = string
}
