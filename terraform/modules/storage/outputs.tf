# Storage Module - Outputs
output "storage_account_id" {
  description = "Storage account ID"
  value       = azurerm_storage_account.main.id
}

output "storage_account_name" {
  description = "Storage account name"
  value       = azurerm_storage_account.main.name
}

output "file_share_name" {
  description = "File share name"
  value       = azurerm_storage_share.main.name
}

output "private_endpoint_id" {
  description = "Private endpoint ID"
  value       = azurerm_private_endpoint.main.id
}
