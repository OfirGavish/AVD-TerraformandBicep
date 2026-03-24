# Resource Group
output "resource_group_name" {
  description = "The name of the resource group"
  value       = azurerm_resource_group.avd.name
}

output "resource_group_id" {
  description = "The ID of the resource group"
  value       = azurerm_resource_group.avd.id
}

# Network
output "vnet_name" {
  description = "The name of the virtual network"
  value       = module.network.vnet_name
}

output "vnet_id" {
  description = "The ID of the virtual network"
  value       = module.network.vnet_id
}

output "avd_subnet_id" {
  description = "The ID of the AVD subnet"
  value       = module.network.avd_subnet_id
}

# AVD Host Pool
output "host_pool_name" {
  description = "The name of the AVD host pool"
  value       = module.hostpool.host_pool_name
}

output "host_pool_id" {
  description = "The ID of the AVD host pool"
  value       = module.hostpool.host_pool_id
}

output "workspace_name" {
  description = "The name of the AVD workspace"
  value       = module.hostpool.workspace_name
}

output "workspace_id" {
  description = "The ID of the AVD workspace"
  value       = module.hostpool.workspace_id
}

# Storage
output "storage_account_name" {
  description = "The name of the storage account"
  value       = module.storage.storage_account_name
}

output "file_share_name" {
  description = "The name of the file share"
  value       = module.storage.file_share_name
}

# Key Vault
output "key_vault_name" {
  description = "The name of the Key Vault"
  value       = module.keyvault.key_vault_name
}

output "key_vault_id" {
  description = "The ID of the Key Vault"
  value       = module.keyvault.key_vault_id
}

# Monitoring
output "log_analytics_workspace_id" {
  description = "The ID of the Log Analytics workspace"
  value       = var.enable_monitoring ? module.monitoring[0].workspace_id : null
}

output "log_analytics_workspace_name" {
  description = "The name of the Log Analytics workspace"
  value       = var.enable_monitoring ? module.monitoring[0].workspace_name : null
}

# Session Hosts
output "session_host_names" {
  description = "The names of the session host VMs"
  value       = module.sessionhosts.vm_names
}

# Portal Links
output "azure_portal_url" {
  description = "Azure Portal URL for the resource group"
  value       = "https://portal.azure.com/#@/resource${azurerm_resource_group.avd.id}/overview"
}
