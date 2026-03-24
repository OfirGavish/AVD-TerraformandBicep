# Terraform Deployment Guide

This guide provides detailed instructions for deploying Azure Virtual Desktop using Terraform.

## Prerequisites

- Terraform 1.5.0 or later
- Azure CLI 2.0 or later (authenticated)
- Azure subscription with appropriate permissions
- Active Directory domain (for domain join)

## Installation

### Windows (using winget)

```powershell
winget install Hashicorp.Terraform
```

### Verify Installation

```bash
terraform version
```

## Configuration

### 1. Backend Configuration

For production deployments, configure remote state storage in `backend.tf`:

```hcl
terraform {
  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "sttfstate<uniqueid>"
    container_name       = "tfstate"
    key                  = "avd.terraform.tfstate"
  }
}
```

Create the storage account:

```bash
# Create resource group
az group create --name rg-terraform-state --location eastus

# Create storage account
az storage account create \
  --name sttfstate$RANDOM \
  --resource-group rg-terraform-state \
  --location eastus \
  --sku Standard_LRS

# Create container
az storage container create \
  --name tfstate \
  --account-name sttfstate<uniqueid>
```

### 2. Create terraform.tfvars

Copy the example file:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars`:

```hcl
location      = "eastus"
environment   = "dev"
workload_name = "avd"

# Network
vnet_address_prefix   = "10.0.0.0/16"
subnet_address_prefix = "10.0.1.0/24"

# Session Hosts
vm_size  = "Standard_D4s_v5"
vm_count = 2

# IMPORTANT: Set passwords via environment variables
# vm_admin_password    = "..." # DON'T COMMIT THIS
# domain_join_password = "..." # DON'T COMMIT THIS
```

### 3. Set Sensitive Variables

Use environment variables for secrets:

```bash
# Linux/macOS
export TF_VAR_vm_admin_password="YourSecurePassword"
export TF_VAR_domain_join_password="YourDomainPassword"

# Windows PowerShell
$env:TF_VAR_vm_admin_password="YourSecurePassword"
$env:TF_VAR_domain_join_password="YourDomainPassword"
```

Or use Azure Key Vault:

```bash
export TF_VAR_vm_admin_password=$(az keyvault secret show --name vm-admin-password --vault-name <vault-name> --query value -o tsv)
```

## Deployment Workflow

### 1. Initialize Terraform

```bash
cd terraform
terraform init
```

This downloads required providers and initializes the backend.

### 2. Format Code

```bash
terraform fmt -recursive
```

### 3. Validate Configuration

```bash
terraform validate
```

### 4. Plan Deployment

```bash
terraform plan -out=tfplan
```

Review the plan carefully before applying.

### 5. Apply Changes

```bash
terraform apply tfplan
```

Or with auto-approval (use with caution):

```bash
terraform apply -auto-approve
```

### 6. View Outputs

```bash
terraform output
```

Get specific output:

```bash
terraform output resource_group_name
terraform output azure_portal_url
```

## State Management

### View State

```bash
terraform show
```

### List Resources

```bash
terraform state list
```

### Inspect Resource

```bash
terraform state show azurerm_virtual_desktop_host_pool.main
```

## Updating Infrastructure

### Update Variables

1. Modify `terraform.tfvars`
2. Run `terraform plan` to preview changes
3. Run `terraform apply` to apply changes

### Import Existing Resources

```bash
terraform import module.network.azurerm_virtual_network.main /subscriptions/<sub-id>/resourceGroups/<rg>/providers/Microsoft.Network/virtualNetworks/<vnet-name>
```

## Destroying Infrastructure

### Destroy Specific Resource

```bash
terraform destroy -target=module.sessionhosts
```

### Destroy All Resources

```bash
terraform destroy
```

Review the plan and type `yes` to confirm.

## Workspace Management

Terraform workspaces allow managing multiple environments:

```bash
# Create workspace
terraform workspace new prod

# List workspaces
terraform workspace list

# Switch workspace
terraform workspace select dev

# Show current workspace
terraform workspace show
```

## Troubleshooting

### Issue: State Lock Errors

**Solution:** Force unlock (use with caution):

```bash
terraform force-unlock <lock-id>
```

### Issue: Provider Authentication

**Solution:** Re-authenticate with Azure:

```bash
az login
az account set --subscription "YOUR_SUBSCRIPTION_ID"
```

### Issue: Resource Already Exists

**Solution:** Import the resource or remove from state:

```bash
terraform import <resource_address> <resource_id>
# OR
terraform state rm <resource_address>
```

### Issue: Validation Errors

**Solution:** Run validation to see detailed errors:

```bash
terraform validate
```

## Best Practices

1. **Version Control**: Commit `.tf` files, **NOT** `.tfvars` with secrets
2. **State Management**: Use remote backend for team collaboration
3. **Variables**: Use variables for all configurable values
4. **Modules**: Keep modules small and focused
5. **Naming**: Follow consistent naming conventions
6. **Documentation**: Document complex logic with comments
7. **Linting**: Use `terraform fmt` and `tflint`
8. **Testing**: Test in dev environment before production

## CI/CD Integration

### GitHub Actions

See [.github/workflows/terraform-deploy.yml](.github/workflows/terraform-deploy.yml)

Required secrets:
- `AZURE_CLIENT_ID`
- `AZURE_TENANT_ID`
- `AZURE_SUBSCRIPTION_ID`
- `VM_ADMIN_PASSWORD`
- `DOMAIN_JOIN_PASSWORD`

### Azure DevOps

See [pipelines/azure-pipelines-terraform.yml](pipelines/azure-pipelines-terraform.yml)

Required variable group: `AVD-Secrets`

## Advanced Features

### Conditional Resources

Resources are created conditionally based on variables:

```hcl
enable_bastion    = true   # Creates Azure Bastion
enable_monitoring = true   # Creates Log Analytics
```

### Auto-scaling

Configure auto-scaling (requires additional setup):

```hcl
# In sessionhosts module
autoscale_enabled = true
min_session_hosts = 2
max_session_hosts = 10
```

### Multi-region Deployment

Deploy to multiple regions by creating separate workspaces or modules:

```bash
terraform workspace new eastus
terraform apply -var="location=eastus"

terraform workspace new westus
terraform apply -var="location=westus"
```

## Cost Optimization

1. Use B-series VMs for dev/test: `vm_size = "Standard_B2ms"`
2. Enable Start VM on Connect
3. Implement auto-shutdown schedules
4. Use spot instances for non-production

## Next Steps

- Set up Azure Monitor alerts
- Configure backup policies
- Implement disaster recovery
- Set up compliance monitoring
- Configure cost management alerts
