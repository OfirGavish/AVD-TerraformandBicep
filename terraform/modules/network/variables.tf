# Network Module - Variables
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

variable "vnet_address_prefix" {
  description = "Virtual network address prefix"
  type        = string
}

variable "subnet_address_prefix" {
  description = "AVD subnet address prefix"
  type        = string
}

variable "bastion_subnet_prefix" {
  description = "Bastion subnet prefix"
  type        = string
}

variable "enable_bastion" {
  description = "Enable Azure Bastion"
  type        = bool
}

variable "tags" {
  description = "Resource tags"
  type        = map(string)
}
