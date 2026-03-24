# Session Hosts Module - Outputs
output "vm_names" {
  description = "VM names"
  value       = azurerm_windows_virtual_machine.main[*].name
}

output "vm_ids" {
  description = "VM IDs"
  value       = azurerm_windows_virtual_machine.main[*].id
}
