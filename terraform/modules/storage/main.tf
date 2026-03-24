# Storage Module - Main Configuration

locals {
  storage_account_name = "st${var.workload_name}${var.environment}${var.suffix}"
  file_share_name      = "fslogix-profiles"
}

# Storage Account
resource "azurerm_storage_account" "main" {
  name                     = local.storage_account_name
  resource_group_name      = var.resource_group_name
  location                 = var.location
  account_tier             = split("_", var.storage_sku)[0]
  account_replication_type = split("_", var.storage_sku)[1]
  account_kind             = "FileStorage"
  min_tls_version          = "TLS1_2"
  
  allow_nested_items_to_be_public = false
  public_network_access_enabled   = false

  network_rules {
    default_action = "Deny"
    bypass         = ["AzureServices"]
  }

  azure_files_authentication {
    directory_type = "AADDS"
  }

  tags = var.tags
}

# File Share
resource "azurerm_storage_share" "main" {
  name                 = local.file_share_name
  storage_account_name = azurerm_storage_account.main.name
  quota                = var.share_quota_gb
  enabled_protocol     = "SMB"
}

# Private Endpoint
resource "azurerm_private_endpoint" "main" {
  name                = "pe-${local.storage_account_name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = "pe-${local.storage_account_name}"
    private_connection_resource_id = azurerm_storage_account.main.id
    is_manual_connection           = false
    subresource_names              = ["file"]
  }
}

# Private DNS Zone
resource "azurerm_private_dns_zone" "main" {
  name                = "privatelink.file.core.windows.net"
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

# Private DNS Zone Group
resource "azurerm_private_dns_zone_virtual_network_link" "main" {
  name                  = "dns-link-${local.storage_account_name}"
  resource_group_name   = var.resource_group_name
  private_dns_zone_name = azurerm_private_dns_zone.main.name
  virtual_network_id    = data.azurerm_subnet.main.virtual_network_id
}

data "azurerm_subnet" "main" {
  id = var.subnet_id
}
