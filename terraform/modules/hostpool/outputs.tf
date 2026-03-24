# Host Pool Module - Outputs
output "host_pool_id" {
  description = "Host pool ID"
  value       = azurerm_virtual_desktop_host_pool.main.id
}

output "host_pool_name" {
  description = "Host pool name"
  value       = azurerm_virtual_desktop_host_pool.main.name
}

output "workspace_id" {
  description = "Workspace ID"
  value       = azurerm_virtual_desktop_workspace.main.id
}

output "workspace_name" {
  description = "Workspace name"
  value       = azurerm_virtual_desktop_workspace.main.name
}

output "app_group_id" {
  description = "Application group ID"
  value       = azurerm_virtual_desktop_application_group.main.id
}

output "registration_token" {
  description = "Registration token for session hosts"
  value       = azurerm_virtual_desktop_host_pool_registration_info.main.token
  sensitive   = true
}
