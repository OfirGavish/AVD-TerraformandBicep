# Session Hosts Module - Variables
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

variable "vm_size" {
  description = "VM size"
  type        = string
}

variable "vm_count" {
  description = "Number of VMs"
  type        = number
}

variable "image_publisher" {
  description = "Image publisher"
  type        = string
}

variable "image_offer" {
  description = "Image offer"
  type        = string
}

variable "image_sku" {
  description = "Image SKU"
  type        = string
}

variable "image_version" {
  description = "Image version"
  type        = string
}

variable "subnet_id" {
  description = "Subnet ID"
  type        = string
}

variable "host_pool_name" {
  description = "Host pool name"
  type        = string
}

variable "host_pool_token" {
  description = "Host pool registration token"
  type        = string
  sensitive   = true
}

variable "admin_username" {
  description = "Admin username"
  type        = string
}

variable "admin_password" {
  description = "Admin password"
  type        = string
  sensitive   = true
}

variable "domain_name" {
  description = "Domain name"
  type        = string
}

variable "domain_ou_path" {
  description = "Domain OU path"
  type        = string
}

variable "domain_username" {
  description = "Domain username"
  type        = string
}

variable "domain_password" {
  description = "Domain password"
  type        = string
  sensitive   = true
}

variable "storage_account_name" {
  description = "Storage account name"
  type        = string
}

variable "file_share_name" {
  description = "File share name"
  type        = string
}

variable "tags" {
  description = "Resource tags"
  type        = map(string)
}
