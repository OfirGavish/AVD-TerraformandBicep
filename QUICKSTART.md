# 🚀 Quick Start Guide

Get your Azure Virtual Desktop with Entra Join and Intune Management up and running in minutes!

## Architecture Overview

✅ **Entra Joined Session Hosts** - No AD domain required  
✅ **Intune MDM Management** - Modern device management  
✅ **Multi-Region Deployment** - Host Pool in North Europe, VMs in Israel Central  
✅ **Automatic RBAC Assignments** - Windows365 Provisioning Group pre-configured  

## Choose Your Path

### Option 1: Azure Developer CLI (azd) - Recommended ⭐

```powershell
# 1. Login to Azure
azd auth login

# 2. Initialize environment
azd env new <environment-name>

# 3. Deploy everything with one command
azd up
```

**What `azd up` does:**
- Provisions all Azure resources (Host Pool, VMs, Storage, Networking)
- Configures Entra Join for session hosts
- Enables Intune MDM enrollment
- Assigns RBAC permissions to Windows365 Provisioning Group
- Sets up monitoring and diagnostics

### Option 2: Bicep (Direct deployment)

```powershell
# 1. Navigate to bicep directory
cd bicep

# 2. Login to Azure
az login

# 3. Deploy
.\deploy.ps1 -Location "eastus" -Environment "dev"
```

### Option 2: Terraform (Recommended for multi-cloud)

```bash
# 1. Navigate to terraform directory
cd terraform

# 2. Copy and edit variables
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your settings

# 3. Set passwords (don't commit these!)
export TF_VAR_vm_admin_password="YourSecurePassword123!"
export TF_VAR_domain_join_password="YourDomainPassword123!"

# 4. Deploy
terraform init
terraform plan
terraform apply
```

## What Gets Deployed

✅ **Host Pool** - Deployed in North Europe  
✅ **Session Host VMs** - Deployed in Israel Central (israelcentral)  
✅ **Entra Join** - VMs joined to Microsoft Entra ID (no AD domain needed)  
✅ **Intune Management** - Automatic MDM enrollment  
✅ **Storage Account** - FSLogix profile storage with Azure Files Premium  
✅ **Virtual Network** - With subnets and NSGs  
✅ **RBAC Assignments** - Desktop Virtualization User + VM User Login roles  
✅ **Log Analytics** - For monitoring and diagnostics  
✅ **Key Vault** - For secrets management  

## After Deployment

### 1. Users Already Assigned!

The **Windows365 Provisioning Group** (`e767e1cb-1e46-48da-be22-635c360fb64e`) is automatically assigned with:
- Desktop Virtualization User role
- Virtual Machine User Login role
- Desktop Virtualization Power On Off Contributor role

Users in this group can immediately access the AVD environment.

### 2. Add More Users (Optional)

```bash
# Get application group ID
APP_GROUP_ID=$(az desktopvirtualization applicationgroup list \
  --resource-group <your-rg-name> \
  --query "[0].id" -o tsv)

# Assign additional user
az role assignment create \
  --assignee user@domain.com \
  --role "Desktop Virtualization User" \
  --scope $APP_GROUP_ID
```

### 3. Connect to Desktop

1. Go to https://client.wvd.microsoft.com/arm/webclient
2. Sign in with assigned user
3. Click on the desktop to connect

## Configuration Presets

### Current Configuration (main.bicepparam)

```bicep
location = 'northeurope'           // Host Pool location
sessionHostLocation = 'israelcentral'  // VMs location
enableIntuneEnrollment = true      // Intune MDM
assignmentGroupId = 'e767e1cb-1e46-48da-be22-635c360fb64e'
```

### Development (Cost-Optimized)

```hcl
# terraform.tfvars or main.bicepparam
environment = "dev"
vm_size     = "Standard_D2s_v5"  # Smaller VM
vm_count    = 1                   # Single host
```

### Production (Performance)

```hcl
environment = "prod"
vm_size     = "Standard_D4s_v5"  # Larger VM
vm_count    = 4                   # Multiple hosts
```

### High Performance (GPU)

```hcl
vm_size     = "Standard_NV6"     # GPU-enabled
image_sku   = "win11-23h2-ent"   # Enterprise
```

## Common Customizations

### Change Region

```bash
# Bicep
.\deploy.ps1 -Location "westus2"

# Terraform
terraform apply -var="location=westus2"
```

### Add More Session Hosts

```hcl
# Edit terraform.tfvars or main.bicepparam
vm_count = 5  # Increase from 2 to 5
```

### Enable Azure Bastion

```hcl
enable_bastion = true
```

## Estimated Costs

| Component | Monthly Cost (USD) |
|-----------|-------------------|
| 2x D4s_v5 VMs (pooled) | ~$350 |
| Premium Storage | ~$50 |
| Networking | ~$25 |
| Log Analytics | ~$10 |
| **Total** | **~$435/month** |

*Costs vary by region and usage*

## Troubleshooting

### Can't connect to desktop?

1. Check user is assigned to application group
2. Verify session hosts are running
3. Check domain join status

### Domain join failed?

1. Verify domain credentials in Key Vault
2. Check network connectivity to DC
3. Verify OU path is correct

### FSLogix not working?

1. Check storage account permissions
2. Verify SMB connectivity from VMs
3. Review FSLogix logs on session hosts

## Need Help?

- 📖 [Full Bicep Guide](BICEP-GUIDE.md)
- 📖 [Full Terraform Guide](TERRAFORM-GUIDE.md)
- 📖 [CI/CD Setup Guide](CICD-GUIDE.md)
- 📖 [Main README](README.md)

## Clean Up

Remove all resources when done:

```bash
# Bicep
az group delete --name rg-avd-dev-eastus --yes

# Terraform
terraform destroy
```

---

**Time to deployment:** ~15-20 minutes  
**Difficulty:** ⭐⭐⭐ (Intermediate)  
**Prerequisites:** Azure subscription, AD domain

Happy deploying! 🎉
