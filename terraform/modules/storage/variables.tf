# Storage Module - Variables
variable "resource_group_name" {
  description = "Resource group name"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "workload_name" {
  description = "Workload name"
  type        = string
}

variable "suffix" {
  description = "Unique suffix"
  type        = string
}

variable "storage_sku" {
  description = "Storage SKU"
  type        = string
}

variable "share_quota_gb" {
  description = "File share quota in GB"
  type        = number
}

variable "subnet_id" {
  description = "Subnet ID for private endpoint"
  type        = string
}

variable "tags" {
  description = "Resource tags"
  type        = map(string)
}
