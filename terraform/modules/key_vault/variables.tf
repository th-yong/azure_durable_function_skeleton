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

variable "vnet_id" {
  type = string
}

variable "private_endpoint_subnet_id" {
  type = string
}

variable "key_vault_name" {
  type    = string
  default = null
}

variable "key_vault_sku_name" {
  type    = string
  default = "standard"
}

variable "key_vault_soft_delete_retention_days" {
  type    = number
  default = 7
}

variable "key_vault_purge_protection_enabled" {
  type    = bool
  default = true
}

variable "key_vault_public_network_access_enabled" {
  type    = bool
  default = false
}

variable "storage_connection_string" {
  type      = string
  sensitive = true
}

variable "search_primary_key" {
  type      = string
  sensitive = true
}

variable "create_openai" {
  type = bool
}

variable "openai_primary_key" {
  type      = string
  default   = null
  sensitive = true
}
