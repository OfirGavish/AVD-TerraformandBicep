# Host Pool Module - Main Configuration

locals {
  host_pool_name = "vdpool-${var.workload_name}-${var.environment}-${var.location}"
  workspace_name = "vdws-${var.workload_name}-${var.environment}-${var.location}"
  app_group_name = "vdag-${var.workload_name}-${var.environment}-${var.location}"
}

# Host Pool Registration Token Expiration
resource "time_rotating" "avd_token" {
  rotation_days = 30
}

# AVD Host Pool
resource "azurerm_virtual_desktop_host_pool" "main" {
  name                     = local.host_pool_name
  location                 = var.location
  resource_group_name      = var.resource_group_name
  type                     = var.host_pool_type
  maximum_sessions_allowed = var.max_session_limit
  load_balancer_type       = var.load_balancer_type
  friendly_name            = var.friendly_name
  validate_environment     = var.validation_environment
  preferred_app_group_type = "Desktop"
  start_vm_on_connect      = true
  tags                     = var.tags

  custom_rdp_properties = join(";", [
    "drivestoredirect:s:*",
    "audiomode:i:0",
    "videoplaybackmode:i:1",
    "redirectclipboard:i:1",
    "redirectprinters:i:1",
    "devicestoredirect:s:*",
    "redirectcomports:i:1",
    "redirectsmartcards:i:1",
    "usbdevicestoredirect:s:*",
    "enablecredsspsupport:i:1",
    "use multimon:i:1"
  ])
}

# Registration Token
resource "azurerm_virtual_desktop_host_pool_registration_info" "main" {
  hostpool_id     = azurerm_virtual_desktop_host_pool.main.id
  expiration_date = time_rotating.avd_token.rotation_rfc3339
}

# Application Group
resource "azurerm_virtual_desktop_application_group" "main" {
  name                = local.app_group_name
  location            = var.location
  resource_group_name = var.resource_group_name
  type                = "Desktop"
  host_pool_id        = azurerm_virtual_desktop_host_pool.main.id
  friendly_name       = "Desktop Application Group"
  tags                = var.tags
}

# AVD Workspace
resource "azurerm_virtual_desktop_workspace" "main" {
  name                = local.workspace_name
  location            = var.location
  resource_group_name = var.resource_group_name
  friendly_name       = var.friendly_name
  tags                = var.tags
}

# Workspace Application Group Association
resource "azurerm_virtual_desktop_workspace_application_group_association" "main" {
  workspace_id         = azurerm_virtual_desktop_workspace.main.id
  application_group_id = azurerm_virtual_desktop_application_group.main.id
}

# Diagnostic Settings
resource "azurerm_monitor_diagnostic_setting" "hostpool" {
  count                      = var.log_analytics_workspace_id != null ? 1 : 0
  name                       = "diag-${local.host_pool_name}"
  target_resource_id         = azurerm_virtual_desktop_host_pool.main.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "Checkpoint"
  }

  enabled_log {
    category = "Error"
  }

  enabled_log {
    category = "Management"
  }

  enabled_log {
    category = "Connection"
  }

  enabled_log {
    category = "HostRegistration"
  }
}
