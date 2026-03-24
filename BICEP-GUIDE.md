# Bicep Deployment Guide

This guide provides detailed instructions for deploying Azure Virtual Desktop using Bicep templates.

## Prerequisites

- Azure CLI 2.20.0 or later
- Bicep CLI (automatically installed with Azure CLI)
- Azure subscription with appropriate permissions
- Active Directory domain (for domain join)

## Configuration

### 1. Update Parameters

Edit `main.bicepparam` to customize your deployment:

```bicep
param location = 'eastus'  // Change to your preferred region
param environment = 'dev'  // dev, test, or prod
param workloadName = 'avd'

// Network Configuration
param networkConfig = {
  vnetAddressPrefix: '10.0.0.0/16'
  subnetAddressPrefix: '10.0.1.0/24'
  bastionSubnetPrefix: '10.0.255.0/26'
}

// Session Host Configuration
param sessionHostConfig = {
  vmSize: 'Standard_D4s_v5'  // Adjust VM size based on workload
  vmCount: 2                  // Number of session hosts
  // ...
}
```

### 2. Secure Secrets

**Important:** Do NOT commit passwords in parameter files!

Use Azure Key Vault references:

```bicep
param sessionHostConfig = {
  adminPassword: az.getSecret('<key-vault-id>', 'vm-admin-password')
}
```

Or use environment variables during deployment:

```bash
export VM_ADMIN_PASSWORD="YourSecurePassword"
```

## Deployment Methods

### Method 1: PowerShell Script (Recommended)

```powershell
cd bicep
.\deploy.ps1 -Location "eastus" -Environment "dev"
```

With what-if analysis:

```powershell
.\deploy.ps1 -Location "eastus" -Environment "dev" -WhatIf
```

### Method 2: Azure CLI

```bash
# Login
az login
az account set --subscription "YOUR_SUBSCRIPTION_ID"

# Deploy
az deployment sub create \
  --name "avd-deployment-$(date +%Y%m%d-%H%M%S)" \
  --location eastus \
  --template-file main.bicep \
  --parameters main.bicepparam \
  --parameters location=eastus \
  --parameters environment=dev
```

### Method 3: Azure Portal

1. Navigate to Azure Portal
2. Search for "Deploy a custom template"
3. Click "Build your own template in the editor"
4. Upload `main.bicep`
5. Fill in parameters
6. Review and create

## Validation

Before deploying, validate your templates:

```bash
# Validate syntax
az bicep build --file main.bicep

# Validate deployment
az deployment sub validate \
  --location eastus \
  --template-file main.bicep \
  --parameters main.bicepparam

# Preview changes
az deployment sub what-if \
  --location eastus \
  --template-file main.bicep \
  --parameters main.bicepparam
```

## Post-Deployment

### 1. Verify Resources

```bash
# List resources in the resource group
az resource list --resource-group rg-avd-dev-eastus --output table

# Check host pool status
az desktopvirtualization hostpool show \
  --name vdpool-avd-dev-eastus \
  --resource-group rg-avd-dev-eastus
```

### 2. Assign Users

```bash
# Assign users to application group
az role assignment create \
  --assignee user@domain.com \
  --role "Desktop Virtualization User" \
  --scope /subscriptions/<subscription-id>/resourceGroups/<rg-name>/providers/Microsoft.DesktopVirtualization/applicationGroups/<app-group-name>
```

### 3. Test Connectivity

1. Go to https://client.wvd.microsoft.com/arm/webclient
2. Sign in with assigned user
3. Connect to the desktop

## Cleanup

To remove all resources:

```bash
az group delete --name rg-avd-dev-eastus --yes --no-wait
```

## Troubleshooting

### Issue: Domain Join Fails

**Solution:** Verify domain credentials in Key Vault and ensure network connectivity to domain controller.

### Issue: Session Hosts Not Registering

**Solution:** Check that the host pool registration token hasn't expired. Regenerate if needed:

```bash
az desktopvirtualization hostpool update \
  --name vdpool-avd-dev-eastus \
  --resource-group rg-avd-dev-eastus \
  --registration-info expiration-time="2024-12-31T23:59:59.000Z"
```

### Issue: FSLogix Profile Issues

**Solution:** Verify storage account permissions and SMB connectivity from session hosts.

## Best Practices

1. **Use Parameter Files**: Keep different parameter files for each environment
2. **Key Vault Integration**: Store all secrets in Azure Key Vault
3. **Tagging**: Apply consistent tags for cost tracking and governance
4. **Monitoring**: Enable diagnostic settings on all resources
5. **Backup**: Configure backup for session host VMs if using persistent desktops
6. **Update Management**: Use Azure Update Management for patching

## Next Steps

- Configure conditional access policies
- Set up auto-scaling
- Implement disaster recovery
- Configure multi-region deployment
