# Network Module - Outputs
output "vnet_id" {
  description = "Virtual network ID"
  value       = azurerm_virtual_network.main.id
}

output "vnet_name" {
  description = "Virtual network name"
  value       = azurerm_virtual_network.main.name
}

output "avd_subnet_id" {
  description = "AVD subnet ID"
  value       = azurerm_subnet.avd.id
}

output "bastion_id" {
  description = "Bastion host ID"
  value       = var.enable_bastion ? azurerm_bastion_host.main[0].id : null
}
