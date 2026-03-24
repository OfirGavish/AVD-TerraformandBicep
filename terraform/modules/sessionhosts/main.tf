# Session Hosts Module - Main Configuration

locals {
  vm_name_prefix  = "vm${var.workload_name}${var.environment}"
  nic_name_prefix = "nic-${var.workload_name}-${var.environment}"
}

# Network Interfaces
resource "azurerm_network_interface" "main" {
  count               = var.vm_count
  name                = "${local.nic_name_prefix}-${count.index}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = var.subnet_id
    private_ip_address_allocation = "Dynamic"
  }
}

# Virtual Machines
resource "azurerm_windows_virtual_machine" "main" {
  count               = var.vm_count
  name                = "${local.vm_name_prefix}${count.index}"
  location            = var.location
  resource_group_name = var.resource_group_name
  size                = var.vm_size
  admin_username      = var.admin_username
  admin_password      = var.admin_password
  license_type        = "Windows_Client"
  tags                = var.tags

  network_interface_ids = [
    azurerm_network_interface.main[count.index].id
  ]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
  }

  source_image_reference {
    publisher = var.image_publisher
    offer     = var.image_offer
    sku       = var.image_sku
    version   = var.image_version
  }

  boot_diagnostics {
    storage_account_uri = null
  }

  identity {
    type = "SystemAssigned"
  }
}

# Domain Join Extension
resource "azurerm_virtual_machine_extension" "domain_join" {
  count                      = var.vm_count
  name                       = "JsonADDomainExtension"
  virtual_machine_id         = azurerm_windows_virtual_machine.main[count.index].id
  publisher                  = "Microsoft.Compute"
  type                       = "JsonADDomainExtension"
  type_handler_version       = "1.3"
  auto_upgrade_minor_version = true

  settings = jsonencode({
    Name    = var.domain_name
    OUPath  = var.domain_ou_path
    User    = var.domain_username
    Restart = "true"
    Options = "3"
  })

  protected_settings = jsonencode({
    Password = var.domain_password
  })
}

# AVD Agent Extension
resource "azurerm_virtual_machine_extension" "avd_agent" {
  count                      = var.vm_count
  name                       = "AddSessionHost"
  virtual_machine_id         = azurerm_windows_virtual_machine.main[count.index].id
  publisher                  = "Microsoft.PowerShell"
  type                       = "DSC"
  type_handler_version       = "2.73"
  auto_upgrade_minor_version = true

  settings = jsonencode({
    modulesUrl            = "https://wvdportalstorageblob.blob.core.windows.net/galleryartifacts/Configuration_1.0.02714.342.zip"
    configurationFunction = "Configuration.ps1\\AddSessionHost"
    properties = {
      hostPoolName          = var.host_pool_name
      registrationInfoToken = var.host_pool_token
      aadJoin               = false
    }
  })

  depends_on = [azurerm_virtual_machine_extension.domain_join]
}

# FSLogix Configuration Extension
resource "azurerm_virtual_machine_extension" "fslogix" {
  count                      = var.vm_count
  name                       = "ConfigureFSLogix"
  virtual_machine_id         = azurerm_windows_virtual_machine.main[count.index].id
  publisher                  = "Microsoft.Compute"
  type                       = "CustomScriptExtension"
  type_handler_version       = "1.10"
  auto_upgrade_minor_version = true

  settings = jsonencode({
    commandToExecute = "powershell.exe -ExecutionPolicy Unrestricted -Command \"New-Item -Path 'HKLM:\\SOFTWARE\\FSLogix\\Profiles' -Force; Set-ItemProperty -Path 'HKLM:\\SOFTWARE\\FSLogix\\Profiles' -Name 'Enabled' -Value 1 -Type DWord; Set-ItemProperty -Path 'HKLM:\\SOFTWARE\\FSLogix\\Profiles' -Name 'VHDLocations' -Value '\\\\${var.storage_account_name}.file.core.windows.net\\${var.file_share_name}' -Type MultiString\""
  })

  depends_on = [azurerm_virtual_machine_extension.avd_agent]
}
