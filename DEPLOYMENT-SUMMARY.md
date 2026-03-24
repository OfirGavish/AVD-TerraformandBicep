# 🎯 AVD Deployment Summary - Entra Join Configuration

## ✅ Changes Implemented

### 1. Architecture Changes

#### **Removed:**
- ❌ Active Directory domain join requirement
- ❌ `JsonADDomainExtension` VM extension
- ❌ Domain join credentials (domainJoinConfig)
- ❌ Domain controller dependency

#### **Added:**
- ✅ Microsoft Entra ID join (`AADLoginForWindows` extension)
- ✅ Intune MDM automatic enrollment
- ✅ Multi-region support (Host Pool + Session Hosts)
- ✅ Automatic RBAC assignments module
- ✅ Azure Developer CLI (azd) support

### 2. Regional Configuration

| Component | Region | Configuration |
|-----------|--------|---------------|
| **Host Pool** | North Europe | `location = 'northeurope'` |
| **Workspace** | North Europe | Follows Host Pool location |
| **Session Hosts** | Israel Central | `sessionHostLocation = 'israelcentral'` |
| **Storage Account** | Israel Central | Follows Session Hosts |
| **Virtual Network** | Israel Central | Follows Session Hosts |

**Reason for split:** AVD service availability in North Europe, but VMs closer to users in Israel for better performance.

### 3. Files Modified

#### **Bicep Templates:**
- ✏️ `bicep/main.bicep`
  - Added `sessionHostLocation` parameter
  - Removed `domainJoinConfig` type and parameter
  - Added `enableIntuneEnrollment` parameter
  - Added `assignmentGroupId` parameter
  - Added RBAC assignments module call

- ✏️ `bicep/modules/sessionhosts.bicep`
  - Replaced `JsonADDomainExtension` with `AADLoginForWindows`
  - Added Intune MDM enrollment (`mdmId: 0000000a-0000-0000-c000-000000000000`)
  - Changed `aadJoin: true` in AVD agent DSC configuration

- ✏️ `bicep/modules/keyvault.bicep`
  - Removed domain join password storage
  - Kept only VM admin password

- ✏️ `bicep/main.bicepparam`
  - Changed `location = 'northeurope'`
  - Added `sessionHostLocation = 'israelcentral'`
  - Removed `domainJoinConfig` section
  - Added `enableIntuneEnrollment = true`
  - Added `assignmentGroupId = 'e767e1cb-1e46-48da-be22-635c360fb64e'`

#### **New Files Created:**
- 🆕 `azure.yaml` - Azure Developer CLI configuration
- 🆕 `bicep/modules/rbac.bicep` - RBAC assignments module
- 🆕 `ENTRA-JOIN-GUIDE.md` - Comprehensive deployment guide
- 🆕 `.azure/dev/.env.template` - Environment variables template

#### **Documentation Updated:**
- 📝 `README.md` - Updated with azd instructions and Entra join info
- 📝 `QUICKSTART.md` - Added azd deployment method
- 📝 This summary file

### 4. RBAC Assignments (Automatic)

The deployment automatically assigns these roles to **Windows365 Provisioning Group**:

```bicep
Group: Windows365 Provisioning Group
Object ID: e767e1cb-1e46-48da-be22-635c360fb64e

Roles Assigned:
├── Desktop Virtualization User
│   └── Scope: Application Group
│   └── Purpose: Access to AVD desktops
│
├── Virtual Machine User Login  
│   └── Scope: Resource Group
│   └── Purpose: Login to Entra-joined VMs
│
└── Desktop Virtualization Power On Off Contributor
    └── Scope: Host Pool
    └── Purpose: Start VM on Connect feature
```

### 5. Deployment Methods

#### **Method 1: Azure Developer CLI (Recommended)**
```powershell
# One command deployment
azd up
```

#### **Method 2: Azure CLI with Bicep**
```powershell
az deployment sub create \
  --location northeurope \
  --template-file bicep/main.bicep \
  --parameters bicep/main.bicepparam
```

#### **Method 3: PowerShell Script**
```powershell
cd bicep
.\deploy.ps1 -Location "northeurope" -Environment "dev"
```

## 📋 Prerequisites

### Azure Subscription Requirements:
- ✅ Contributor or Owner role on subscription/resource group
- ✅ Role assignment permissions for RBAC
- ✅ Access to create resources in North Europe and Israel Central

### Licensing Requirements:
- ✅ Azure Virtual Desktop license (included in M365 E3/E5)
- ✅ Microsoft Intune license (included in M365 E3/E5 or EMS E3/E5)
- ✅ Windows 11 Enterprise multi-session license

### Entra ID Requirements:
- ✅ Group exists: Windows365 Provisioning Group (`e767e1cb-1e46-48da-be22-635c360fb64e`)
- ✅ Users added to the group
- ✅ MDM auto-enrollment configured (optional but recommended)

## 🚀 Quick Deployment Steps

1. **Install Azure Developer CLI:**
   ```powershell
   winget install microsoft.azd
   ```

2. **Clone and navigate:**
   ```powershell
   cd AVD-TerraformandBicep
   ```

3. **Login to Azure:**
   ```powershell
   azd auth login
   ```

4. **Set admin password (secure secret):**
   ```powershell
   azd env set AZURE_AVD_ADMIN_PASSWORD --secret
   # Enter your secure password when prompted
   ```

5. **Deploy:**
   ```powershell
   azd up
   ```

6. **Access AVD:**
   - Go to: https://client.wvd.microsoft.com/arm/webclient
   - Sign in with Entra ID credentials
   - Click desktop to connect

## 🔍 Validation Checklist

After deployment, verify:

- [ ] Host Pool created in North Europe
- [ ] Session Hosts deployed in Israel Central
- [ ] VMs show "Entra joined" in Azure Portal
- [ ] VMs appear in Intune Devices (within 15 minutes)
- [ ] RBAC assignments visible in Access Control (IAM)
- [ ] Users in Windows365 Provisioning Group can access AVD
- [ ] FSLogix profiles created in storage account on first login
- [ ] Log Analytics workspace receiving data
- [ ] No domain join errors in VM extensions

## 🛠️ Troubleshooting Quick Reference

### Issue: Intune enrollment not happening
**Check:**
```powershell
# Verify MDM auto-enrollment in Entra ID
# Azure Portal > Entra ID > Mobility (MDM and MAM) > Microsoft Intune
# User scope: Should be "All" or include Windows365 Provisioning Group
```

### Issue: Users can't login to desktop
**Check:**
```bash
# Verify role assignments
az role assignment list \
  --scope /subscriptions/<sub-id>/resourceGroups/<rg-name> \
  --assignee e767e1cb-1e46-48da-be22-635c360fb64e
```

### Issue: VMs not showing in Intune
**Wait:** Initial enrollment can take 15-30 minutes
**Verify:** AADLoginForWindows extension succeeded
```powershell
az vm extension list \
  --resource-group <rg-name> \
  --vm-name <vm-name> \
  --query "[?name=='AADLoginForWindows']"
```

## 📊 Expected Resources Created

```
Subscription
└── Resource Group: rg-avd-dev-northeurope
    ├── Host Pool (North Europe)
    │   └── Application Group
    │       └── Desktop (default)
    ├── Workspace (North Europe)
    ├── Virtual Network (Israel Central)
    │   ├── Subnet: avd-subnet
    │   └── NSG: nsg-avd-dev
    ├── Virtual Machines (Israel Central) x2
    │   ├── vmavddev0
    │   └── vmavddev1
    ├── Network Interfaces x2
    ├── Storage Account (Israel Central)
    │   └── File Share: fslogix-profiles
    ├── Key Vault (North Europe)
    │   └── Secret: vm-admin-password
    ├── Log Analytics Workspace (North Europe)
    └── Role Assignments x3
```

## 💰 Estimated Monthly Cost

**Development Configuration:**
- VMs: 2x Standard_D4s_v5 (Israel Central): ~$250/month (if running 24/7)
- Storage: Premium Files 100GB: ~$15/month
- Networking: ~$10/month
- Log Analytics: ~$10/month (100GB included)
- **Total: ~$285/month**

**With Start VM on Connect enabled: ~$85-100/month** (VMs only run when needed)

## 📚 Additional Resources

- **Comprehensive Guide:** [ENTRA-JOIN-GUIDE.md](ENTRA-JOIN-GUIDE.md)
- **Quick Start:** [QUICKSTART.md](QUICKSTART.md)
- **Architecture Details:** [README.md](README.md)

## ✅ Summary

Your AVD deployment is now configured with:
- ✅ **No AD domain dependency** - Pure cloud-native with Entra ID
- ✅ **Intune management** - Modern device management
- ✅ **Optimized regions** - Control plane in North Europe, VMs in Israel
- ✅ **Automatic permissions** - Windows365 Provisioning Group pre-configured
- ✅ **One-command deployment** - Using Azure Developer CLI

**Next Step:** Run `azd up` to deploy! 🚀
