# Key Vault Module - Main Configuration

data "azurerm_client_config" "current" {}

locals {
  key_vault_name = "kv-${var.workload_name}-${var.environment}-${var.suffix}"
}

# Key Vault
resource "azurerm_key_vault" "main" {
  name                       = local.key_vault_name
  location                   = var.location
  resource_group_name        = var.resource_group_name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  enable_rbac_authorization  = true
  soft_delete_retention_days = 90
  purge_protection_enabled   = true

  network_acls {
    bypass         = "AzureServices"
    default_action = "Deny"
  }

  tags = var.tags
}

# Domain Join Password Secret
resource "azurerm_key_vault_secret" "domain_password" {
  name         = "domain-join-password"
  value        = var.domain_join_password
  key_vault_id = azurerm_key_vault.main.id
  content_type = "password"

  depends_on = [azurerm_key_vault.main]
}

# VM Admin Password Secret
resource "azurerm_key_vault_secret" "vm_admin_password" {
  name         = "vm-admin-password"
  value        = var.vm_admin_password
  key_vault_id = azurerm_key_vault.main.id
  content_type = "password"

  depends_on = [azurerm_key_vault.main]
}
