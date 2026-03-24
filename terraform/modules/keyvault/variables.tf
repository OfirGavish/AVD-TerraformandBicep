# Key Vault Module - Variables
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

variable "tags" {
  description = "Resource tags"
  type        = map(string)
}

variable "domain_join_password" {
  description = "Domain join password"
  type        = string
  sensitive   = true
}

variable "vm_admin_password" {
  description = "VM admin password"
  type        = string
  sensitive   = true
}
