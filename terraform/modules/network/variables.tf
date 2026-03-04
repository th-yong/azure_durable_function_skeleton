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

variable "function_app_vnet_address_space" {
  type = string
}

variable "function_app_subnet_address_prefix" {
  type = string
}

variable "private_endpoint_subnet_address_prefix" {
  type = string
}
