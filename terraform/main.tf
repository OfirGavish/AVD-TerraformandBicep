# Azure Virtual Desktop Infrastructure - Terraform Configuration

terraform {
  required_version = ">= 1.5.0"
  
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.116.0"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 2.53.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6.0"
    }
    time = {
      source  = "hashicorp/time"
      version = "~> 0.12.0"
    }
  }
}

provider "azurerm" {
  features {
    key_vault {
      purge_soft_delete_on_destroy    = false
      recover_soft_deleted_key_vaults = true
    }
    virtual_machine {
      delete_os_disk_on_deletion     = true
      graceful_shutdown              = false
      skip_shutdown_and_force_delete = false
    }
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
}

# Data sources
data "azurerm_client_config" "current" {}

# Random suffix for unique naming
resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

# Resource Group
resource "azurerm_resource_group" "avd" {
  name     = "rg-${var.workload_name}-${var.environment}-${var.location}"
  location = var.location
  tags     = local.tags
}

# Key Vault Module
module "keyvault" {
  source = "./modules/keyvault"

  resource_group_name = azurerm_resource_group.avd.name
  location            = var.location
  environment         = var.environment
  workload_name       = var.workload_name
  suffix              = random_string.suffix.result
  tags                = local.tags

  domain_join_password = var.domain_join_password
  vm_admin_password    = var.vm_admin_password
}

# Monitoring Module
module "monitoring" {
  source = "./modules/monitoring"
  count  = var.enable_monitoring ? 1 : 0

  resource_group_name = azurerm_resource_group.avd.name
  location            = var.location
  environment         = var.environment
  workload_name       = var.workload_name
  tags                = local.tags
}

# Network Module
module "network" {
  source = "./modules/network"

  resource_group_name    = azurerm_resource_group.avd.name
  location               = var.location
  environment            = var.environment
  workload_name          = var.workload_name
  vnet_address_prefix    = var.vnet_address_prefix
  subnet_address_prefix  = var.subnet_address_prefix
  bastion_subnet_prefix  = var.bastion_subnet_prefix
  enable_bastion         = var.enable_bastion
  tags                   = local.tags
}

# Storage Module
module "storage" {
  source = "./modules/storage"

  resource_group_name = azurerm_resource_group.avd.name
  location            = var.location
  environment         = var.environment
  workload_name       = var.workload_name
  suffix              = random_string.suffix.result
  storage_sku         = var.storage_sku
  share_quota_gb      = var.share_quota_gb
  subnet_id           = module.network.avd_subnet_id
  tags                = local.tags
}

# Host Pool Module
module "hostpool" {
  source = "./modules/hostpool"

  resource_group_name      = azurerm_resource_group.avd.name
  location                 = var.location
  environment              = var.environment
  workload_name            = var.workload_name
  host_pool_type           = var.host_pool_type
  max_session_limit        = var.max_session_limit
  load_balancer_type       = var.load_balancer_type
  friendly_name            = var.host_pool_friendly_name
  validation_environment   = var.validation_environment
  log_analytics_workspace_id = var.enable_monitoring ? module.monitoring[0].workspace_id : null
  tags                     = local.tags
}

# Session Hosts Module
module "sessionhosts" {
  source = "./modules/sessionhosts"

  resource_group_name   = azurerm_resource_group.avd.name
  location              = var.location
  environment           = var.environment
  workload_name         = var.workload_name
  vm_size               = var.vm_size
  vm_count              = var.vm_count
  image_publisher       = var.image_publisher
  image_offer           = var.image_offer
  image_sku             = var.image_sku
  image_version         = var.image_version
  subnet_id             = module.network.avd_subnet_id
  host_pool_name        = module.hostpool.host_pool_name
  host_pool_token       = module.hostpool.registration_token
  admin_username        = var.admin_username
  admin_password        = var.vm_admin_password
  domain_name           = var.domain_name
  domain_ou_path        = var.domain_ou_path
  domain_username       = var.domain_username
  domain_password       = var.domain_join_password
  storage_account_name  = module.storage.storage_account_name
  file_share_name       = module.storage.file_share_name
  tags                  = local.tags

  depends_on = [module.hostpool]
}

# Local variables
locals {
  tags = merge(
    var.tags,
    {
      Environment = var.environment
      Workload    = "AzureVirtualDesktop"
      ManagedBy   = "Terraform"
      DeployedDate = timestamp()
    }
  )
}
