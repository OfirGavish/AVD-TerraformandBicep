# Terraform Backend Configuration
# Uncomment and configure for remote state storage

terraform {
  backend "azurerm" {
    # resource_group_name  = "rg-terraform-state"
    # storage_account_name = "sttfstate<uniqueid>"
    # container_name       = "tfstate"
    # key                  = "avd.terraform.tfstate"
  }
}

# For local development, comment out the backend block above
# State will be stored locally in terraform.tfstate file
