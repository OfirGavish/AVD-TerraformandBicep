# AVD Entra Join & Intune Configuration Guide

## Overview

This AVD deployment has been configured for **modern cloud-native authentication** using Microsoft Entra ID (formerly Azure AD) instead of traditional Active Directory domain join.

## Key Changes from Traditional AVD

### 1. **No Active Directory Domain Required** ✅

**Before (Traditional AVD):**
- Required on-premises AD or Azure AD DS
- Domain controllers needed
- Complex domain join process
- Network connectivity to domain controllers

**After (Entra Join):**
- Direct Entra ID join
- No domain controllers needed
- Cloud-native authentication
- Simplified architecture

### 2. **Intune MDM Management** ✅

Session hosts are automatically enrolled in Microsoft Intune for:
- Device compliance policies
- Configuration management
- Security baselines
- Application deployment
- Conditional access policies

### 3. **Multi-Region Deployment** 🌍

| Component | Region | Reason |
|-----------|--------|--------|
| **Host Pool** | North Europe | AVD control plane available |
| **Workspace** | North Europe | Metadata and workspace config |
| **Session Hosts (VMs)** | Israel Central | Proximity to users |
| **Storage** | Same as VMs | FSLogix performance |
| **Network** | Same as VMs | Connectivity |

**Why this split?**
- Azure Virtual Desktop service has limited regional availability
- Session hosts can be deployed in any region
- This provides optimal latency for users in Israel while using AVD service from North Europe

### 4. **Automatic RBAC Assignments** 🔐

The deployment automatically assigns the following roles to the Windows365 Provisioning Group:

| Role | Scope | Purpose |
|------|-------|---------|
| Desktop Virtualization User | Application Group | Access to AVD desktops |
| Virtual Machine User Login | Resource Group | Login to Entra-joined VMs |
| Desktop Virtualization Power On Off Contributor | Host Pool | Start VM on Connect feature |

**Group Details:**
- **Name**: Windows365 Provisioning Group
- **Object ID**: `e767e1cb-1e46-48da-be22-635c360fb64e`

## Technical Implementation

### Session Host Configuration

#### VM Extensions Applied:

1. **AADLoginForWindows**
   - Publisher: `Microsoft.Azure.ActiveDirectory`
   - Type: `AADLoginForWindows`
   - Version: `2.0`
   - **Intune MDM ID**: `0000000a-0000-0000-c000-000000000000`

2. **AVD Agent (DSC)**
   - Configuration Function: `Configuration.ps1\AddSessionHost`
   - **aadJoin**: `true` (critical setting!)
   - Registers VMs with AVD Host Pool

3. **FSLogix Configuration**
   - Profile redirection to Azure Files
   - UPD location configured automatically

### Authentication Flow

```
User Login → Entra ID Authentication → AVD Gateway → Session Host (Entra Joined) → Intune Compliance Check → Desktop Session
```

## Deployment Methods

### Method 1: Azure Developer CLI (Recommended)

```powershell
# One-command deployment
azd up
```

**Advantages:**
- Fastest deployment
- Integrated environment management
- Built-in CI/CD support
- Repeatable deployments

### Method 2: Direct Bicep Deployment

```powershell
cd bicep
az deployment sub create \
  --location northeurope \
  --template-file main.bicep \
  --parameters main.bicepparam
```

### Method 3: PowerShell Script

```powershell
cd bicep
.\deploy.ps1 -Location "northeurope" -Environment "dev"
```

## Required Permissions

To deploy this infrastructure, you need:

1. **Azure Subscription Permissions:**
   - Contributor or Owner on the subscription
   - Or Contributor on specific resource group

2. **Entra ID Permissions:**
   - Read access to the group (to validate group ID)
   - Role assignment permissions

3. **Intune License:**
   - Users need licenses that include Intune (E3/E5, Microsoft 365 Business Premium, etc.)

## User Experience

### For End Users:

1. **Access AVD:**
   - Navigate to https://client.wvd.microsoft.com/arm/webclient
   - Sign in with Entra ID credentials
   - Click on the desktop to connect

2. **First-Time Setup:**
   - User must be member of Windows365 Provisioning Group
   - Intune compliance policy check
   - FSLogix profile creation on first login

3. **Subsequent Logins:**
   - Fast authentication via Entra ID
   - Roaming profiles via FSLogix
   - Consistent experience across session hosts

## Monitoring & Management

### Intune Management Portal
- Device compliance status
- Configuration profiles
- Application deployment
- Security baselines

### Azure Portal
- AVD Host Pool health
- Session host status
- User sessions
- Performance metrics (Log Analytics)

### Log Analytics Queries

```kusto
// Session host health
Heartbeat
| where Computer contains "vmavd"
| summarize LastHeartbeat = max(TimeGenerated) by Computer

// AVD connections
WVDConnections
| where State == "Connected"
| summarize count() by UserName, bin(TimeGenated, 1h)
```

## Troubleshooting

### Common Issues:

#### 1. Intune Enrollment Failed

**Symptom**: AADLoginForWindows extension succeeds but no Intune enrollment

**Solution:**
- Verify user has Intune license
- Check Conditional Access policies
- Ensure MDM auto-enrollment is configured in Entra ID

```powershell
# Check Intune enrollment status on session host
Get-MsolDevice -RegisteredOwnerUpn user@domain.com
```

#### 2. User Cannot Login to VM

**Symptom**: AVD connects but desktop login fails

**Solution:**
- Verify "Virtual Machine User Login" role assignment
- Check if user is in assigned group
- Review Conditional Access policies

```bash
# Verify role assignments
az role assignment list \
  --scope /subscriptions/<sub-id>/resourceGroups/<rg-name> \
  --assignee e767e1cb-1e46-48da-be22-635c360fb64e
```

#### 3. FSLogix Profile Issues

**Symptom**: Profile not loading or creating

**Solution:**
- Check storage account network access
- Verify Kerberos authentication configured
- Ensure session host has access to file share

```powershell
# Test storage connectivity from session host
Test-NetConnection <storage-account>.file.core.windows.net -Port 445
```

## Cost Optimization

### Current Configuration:
- VM Size: `Standard_D4s_v5` (4 vCPU, 16 GB RAM)
- VM Count: 2
- Storage: Premium_LRS

### Recommendations:

**Development/Test:**
```bicep
vmSize = 'Standard_D2s_v5'  // 2 vCPU, 8 GB RAM
vmCount = 1
storageConfig.sku = 'Standard_LRS'
```

**Production (Performance):**
```bicep
vmSize = 'Standard_D8s_v5'  // 8 vCPU, 32 GB RAM
vmCount = 4
storageConfig.sku = 'Premium_LRS'
```

**Enable Start VM on Connect:**
- VMs automatically stop when not in use
- Start on user connection
- Reduces compute costs by ~60-70%

## Security Considerations

### ✅ Implemented:

1. **Entra ID Authentication** - Modern, cloud-native auth
2. **Intune Compliance** - Device health verification
3. **Key Vault** - Secrets management
4. **NSGs** - Network segmentation
5. **Private Endpoints** - Storage network isolation
6. **RBAC** - Least privilege access
7. **Diagnostic Logging** - Audit trail

### 📋 Additional Recommendations:

1. **Conditional Access Policies:**
   ```
   - Require MFA for AVD access
   - Require compliant device
   - Block legacy authentication
   - Restrict by location
   ```

2. **Intune Compliance Policies:**
   ```
   - Require BitLocker encryption
   - Minimum OS version
   - Require antivirus
   - Password complexity
   ```

3. **Azure Firewall:**
   - Control outbound traffic
   - URL filtering
   - Threat intelligence

## Next Steps

### 1. Post-Deployment Configuration

- [ ] Configure FSLogix advanced settings
- [ ] Set up Azure Backup for VMs
- [ ] Configure autoscale (if using Pooled host pool)
- [ ] Set up Azure Monitor alerts

### 2. Intune Configuration

- [ ] Create compliance policies
- [ ] Deploy security baselines
- [ ] Configure Windows Update rings
- [ ] Deploy required applications

### 3. User Management

- [ ] Add users to Windows365 Provisioning Group
- [ ] Configure Conditional Access policies
- [ ] Set up multi-factor authentication
- [ ] Create user communication plan

### 4. Testing

- [ ] Test user login flow
- [ ] Verify Intune enrollment
- [ ] Test FSLogix profile creation
- [ ] Validate RBAC permissions
- [ ] Performance testing

## References

- [Azure Virtual Desktop Documentation](https://learn.microsoft.com/azure/virtual-desktop/)
- [Entra Join for AVD](https://learn.microsoft.com/azure/virtual-desktop/azure-ad-joined-session-hosts)
- [Intune Integration](https://learn.microsoft.com/mem/intune/fundamentals/what-is-intune)
- [FSLogix Documentation](https://learn.microsoft.com/fslogix/overview)
- [Azure Developer CLI](https://learn.microsoft.com/azure/developer/azure-developer-cli/)

## Support

For issues or questions:
1. Check [troubleshooting section](#troubleshooting) above
2. Review Azure Monitor logs
3. Check Intune device compliance status
4. Review AVD diagnostics in Azure Portal
