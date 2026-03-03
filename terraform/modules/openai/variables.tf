variable "create_openai" {
  type = bool
}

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

variable "openai_sku" {
  type = string
}

variable "openai_chat_deployment_name" {
  type = string
}

variable "openai_embedding_deployment_name" {
  type = string
}

variable "openai_chat_model" {
  type = string
}

variable "openai_embedding_model" {
  type = string
}

variable "openai_chat_model_version" {
  type = string
}

variable "openai_embedding_model_version" {
  type = string
}

variable "openai_chat_deployment_sku" {
  type = string
}

variable "openai_chat_scale_capacity" {
  type = number
}

variable "openai_embedding_scale_type" {
  type = string
}

variable "openai_embedding_scale_capacity" {
  type = number
}
