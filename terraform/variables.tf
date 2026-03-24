# General Configuration
variable "location" {
  description = "Azure region for resources"
  type        = string
  default     = "eastus"
}

variable "environment" {
  description = "Environment name (dev, test, prod)"
  type        = string
  default     = "dev"
  
  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "Environment must be dev, test, or prod."
  }
}

variable "workload_name" {
  description = "Workload identifier for naming"
  type        = string
  default     = "avd"
}

variable "tags" {
  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}

# Network Configuration
variable "vnet_address_prefix" {
  description = "Virtual network address space"
  type        = string
  default     = "10.0.0.0/16"
}

variable "subnet_address_prefix" {
  description = "AVD subnet address prefix"
  type        = string
  default     = "10.0.1.0/24"
}

variable "bastion_subnet_prefix" {
  description = "Azure Bastion subnet prefix"
  type        = string
  default     = "10.0.255.0/26"
}

variable "enable_bastion" {
  description = "Enable Azure Bastion for secure access"
  type        = bool
  default     = false
}

# AVD Host Pool Configuration
variable "host_pool_type" {
  description = "Host pool type (Pooled or Personal)"
  type        = string
  default     = "Pooled"
  
  validation {
    condition     = contains(["Pooled", "Personal"], var.host_pool_type)
    error_message = "Host pool type must be Pooled or Personal."
  }
}

variable "max_session_limit" {
  description = "Maximum session limit per host"
  type        = number
  default     = 10
}

variable "load_balancer_type" {
  description = "Load balancing algorithm (BreadthFirst or DepthFirst)"
  type        = string
  default     = "BreadthFirst"
  
  validation {
    condition     = contains(["BreadthFirst", "DepthFirst"], var.load_balancer_type)
    error_message = "Load balancer type must be BreadthFirst or DepthFirst."
  }
}

variable "host_pool_friendly_name" {
  description = "Friendly name for the host pool"
  type        = string
  default     = "Development AVD Pool"
}

variable "validation_environment" {
  description = "Is this a validation environment"
  type        = bool
  default     = false
}

# Session Host Configuration
variable "vm_size" {
  description = "VM size for session hosts"
  type        = string
  default     = "Standard_D4s_v5"
}

variable "vm_count" {
  description = "Number of session host VMs"
  type        = number
  default     = 2
}

variable "image_publisher" {
  description = "VM image publisher"
  type        = string
  default     = "MicrosoftWindowsDesktop"
}

variable "image_offer" {
  description = "VM image offer"
  type        = string
  default     = "office-365"
}

variable "image_sku" {
  description = "VM image SKU"
  type        = string
  default     = "win11-23h2-avd-m365"
}

variable "image_version" {
  description = "VM image version"
  type        = string
  default     = "latest"
}

variable "admin_username" {
  description = "Local admin username for VMs"
  type        = string
  default     = "avdadmin"
}

variable "vm_admin_password" {
  description = "Local admin password for VMs"
  type        = string
  sensitive   = true
}

# Storage Configuration
variable "storage_sku" {
  description = "Storage account SKU for FSLogix"
  type        = string
  default     = "Premium_LRS"
  
  validation {
    condition     = contains(["Premium_LRS", "Standard_LRS"], var.storage_sku)
    error_message = "Storage SKU must be Premium_LRS or Standard_LRS."
  }
}

variable "share_quota_gb" {
  description = "File share quota in GB"
  type        = number
  default     = 100
}

# Domain Join Configuration
variable "domain_name" {
  description = "Active Directory domain name"
  type        = string
  default     = "contoso.local"
}

variable "domain_ou_path" {
  description = "OU path for domain join"
  type        = string
  default     = "OU=AVD,DC=contoso,DC=local"
}

variable "domain_username" {
  description = "Domain admin username"
  type        = string
  default     = "domainadmin@contoso.local"
}

variable "domain_join_password" {
  description = "Domain admin password"
  type        = string
  sensitive   = true
}

# Monitoring Configuration
variable "enable_monitoring" {
  description = "Enable monitoring and diagnostics"
  type        = bool
  default     = true
}
