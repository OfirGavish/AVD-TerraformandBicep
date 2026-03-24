# Azure Virtual Desktop Infrastructure as Code

[![Bicep CI](../../actions/workflows/bicep-deploy.yml/badge.svg)](../../actions/workflows/bicep-deploy.yml)
[![Terraform CI](../../actions/workflows/terraform-deploy.yml/badge.svg)](../../actions/workflows/terraform-deploy.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

This repository contains Infrastructure as Code (IaC) templates for deploying a complete Azure Virtual Desktop (AVD) environment with **Entra Join** and **Intune Management** using either **Bicep** or **Terraform**.

## 🌟 Key Features

- **Entra Joined Session Hosts** - No Active Directory domain required
- **Intune MDM Management** - Modern device management with automatic enrollment
- **Multi-Region Support** - Host Pool in North Europe, Session Hosts in Israel Central
- **Automatic RBAC** - Pre-configured permissions for specified Entra ID groups
- **Azure Developer CLI (azd)** - One-command deployment experience
- **Production Ready** - FSLogix profiles, monitoring, security best practices

## 🏗️ Architecture

```mermaid
graph TB
    subgraph Subscription["Azure Subscription"]
        subgraph RG["Resource Group"]
            subgraph Network["Network (Session Host Region)"]
                VNet["Virtual Network<br/>10.0.0.0/16"]
                Subnet["AVD Subnet<br/>10.0.1.0/24"]
                NSG["Network Security Group"]
                Bastion["Azure Bastion<br/>(Optional)"]
                VNet --> Subnet
                NSG --> Subnet
            end
            
            subgraph AVD["AVD Control Plane (North Europe)"]
                HP["Host Pool<br/>Pooled / Personal"]
                AG["Application Group"]
                WS["Workspace"]
                HP --> AG --> WS
            end
            
            subgraph Compute["Session Hosts (Israel Central)"]
                VM1["VM 1 - Win11 Multi-session"]
                VM2["VM 2 - Win11 Multi-session"]
                EntraExt["Entra Join Extension<br/>+ Intune MDM"]
                AVDAgent["AVD Agent"]
                FSLogixExt["FSLogix Config"]
                VM1 --> EntraExt --> AVDAgent --> FSLogixExt
            end
            
            subgraph Storage["Storage"]
                SA["Storage Account<br/>Premium Files"]
                FS["File Share<br/>FSLogix Profiles"]
                PE["Private Endpoint"]
                SA --> FS
                PE --> SA
            end
            
            subgraph Security["Security & Monitoring"]
                KV["Key Vault<br/>RBAC + Purge Protection"]
                LA["Log Analytics"]
                AI["Application Insights"]
                RBAC["RBAC Assignments"]
            end
            
            Subnet --> VM1
            Subnet --> VM2
            Subnet --> PE
            HP --> VM1
            HP --> VM2
        end
    end
    
    Users["👥 Users"] -->|"RDP via AVD Gateway"| WS
    Admin["🔧 Admin"] -->|"Secure Access"| Bastion
```

The infrastructure includes:

- **Virtual Network** - Hub-spoke network topology with NSGs
- **AVD Host Pool** - Pooled or Personal desktop configuration (North Europe)
- **Session Hosts** - Entra-joined Windows 11 Multi-session VMs (Israel Central)
- **Entra Join Extension** - AADLoginForWindows with Intune MDM enrollment
- **Storage Account** - FSLogix profile storage with Azure Files Premium
- **Azure Key Vault** - Secrets and certificate management
- **Log Analytics** - Monitoring and diagnostics
- **Azure Bastion** - Secure RDP access (optional)
- **RBAC Assignments** - Automatic role assignments to Entra ID groups

## 📁 Project Structure

```
AVD-TerraformandBicep/
├── bicep/                      # Bicep templates
│   ├── main.bicep             # Main orchestration template
│   ├── main.bicepparam        # Parameters file
│   ├── deploy.ps1             # Deployment script
│   ├── modules/               # Modular components
│   │   ├── network.bicep      # VNet, NSGs, optional Bastion
│   │   ├── hostpool.bicep     # Host Pool, App Group, Workspace
│   │   ├── sessionhosts.bicep # VMs with Entra Join + FSLogix
│   │   ├── storage.bicep      # Storage Account + Private Endpoint
│   │   ├── monitoring.bicep   # Log Analytics + App Insights
│   │   ├── keyvault.bicep     # Key Vault with RBAC
│   │   └── rbac.bicep         # Role assignments for Entra groups
│   └── templates/
│       └── avd-insights-workbook.json
│
├── terraform/                  # Terraform templates
│   ├── main.tf                # Main configuration
│   ├── variables.tf           # Input variables with validation
│   ├── outputs.tf             # Output values
│   ├── backend.tf             # Remote state backend (template)
│   ├── terraform.tfvars.example  # Example variable values
│   └── modules/               # Modular components
│       ├── network/
│       ├── hostpool/
│       ├── sessionhosts/
│       ├── storage/
│       ├── monitoring/
│       └── keyvault/
│
├── .github/
│   ├── workflows/
│   │   ├── bicep-deploy.yml   # GitHub Actions for Bicep (OIDC)
│   │   └── terraform-deploy.yml # GitHub Actions for Terraform (OIDC)
│   └── ISSUE_TEMPLATE/        # Bug report & feature request templates
│
├── pipelines/
│   ├── azure-pipelines-bicep.yml    # Azure DevOps - Bicep
│   └── azure-pipelines-terraform.yml # Azure DevOps - Terraform
│
├── CONTRIBUTING.md             # Contribution guidelines
├── SECURITY.md                 # Security policy
├── LICENSE                     # MIT License
└── README.md
```

## � Configuration

Before deploying, set the required environment variable for the VM admin password:

```powershell
# PowerShell
$env:AVD_ADMIN_PASSWORD = 'YourStrongP@ssw0rd!'

# Bash
export AVD_ADMIN_PASSWORD='YourStrongP@ssw0rd!'
```

Then customize the deployment by editing:

- **Bicep**: `main.bicepparam` — update `location`, `vmSize`, `vmCount`, `assignmentGroupId`, etc.
- **Terraform**: copy `terraform.tfvars.example` to `terraform.tfvars` and fill in your values.

Key parameters:

| Parameter | Default | Description |
|-----------|---------|-------------|
| `location` | `northeurope` | Host Pool & control plane region |
| `sessionHostLocation` | `israelcentral` | Session Host VM region |
| `environment` | `dev` | Environment name (dev/test/prod) |
| `vmSize` | `Standard_D4s_v5` | VM SKU for session hosts |
| `vmCount` | `2` | Number of session host VMs |
| `enableEntraJoin` | `true` | Enable Entra ID join |
| `enableIntuneEnrollment` | `true` | Auto-enroll in Intune MDM |
| `enableBastion` | `false` | Deploy Azure Bastion |
| `enableMonitoring` | `true` | Deploy Log Analytics + App Insights |

## �🚀 Quick Start

### Prerequisites

- Azure subscription with appropriate permissions
- Azure Developer CLI (azd) OR Azure CLI 2.20.0+
- For Terraform: Terraform 1.5+ and Azure Provider 3.0+

### Fastest Way: Azure Developer CLI (azd)

```powershell
# 1. Install azd (if not already installed)
winget install microsoft.azd

# 2. Login to Azure
azd auth login

# 3. Create new environment
azd env new <environment-name>

# 4. Deploy everything
azd up
```

That's it! The deployment will:
- Create all Azure resources
- Configure Entra Join for session hosts
- Enable Intune MDM enrollment
- Assign permissions to Windows365 Provisioning Group
- Set up monitoring and diagnostics

### Option 1: Deploy with Bicep

```powershell
# Navigate to bicep directory
cd bicep

# Login to Azure
az login

# Set subscription
az account set --subscription "YOUR_SUBSCRIPTION_ID"

# Deploy infrastructure
./deploy.ps1 -Location "eastus" -Environment "dev"
```

### Option 2: Deploy with Terraform

```powershell
# Navigate to terraform directory
cd terraform

# Initialize Terraform
terraform init

# Review deployment plan
terraform validate
terraform plan -out=tfplan

# Apply infrastructure
terraform apply tfplan
```

## 🔄 CI/CD Deployment

### GitHub Actions (OIDC — no stored secrets)

The workflows use OpenID Connect federated credentials for secure, secretless authentication.

1. Create an App Registration in Entra ID and configure federated credentials for your GitHub repo
2. Configure these repository secrets:
   - `AZURE_CLIENT_ID` — App Registration Client ID
   - `AZURE_SUBSCRIPTION_ID` — Target subscription
   - `AZURE_TENANT_ID` — Entra ID tenant
3. Push to `main` to trigger deployment, or open a PR to see a what-if preview

### Azure DevOps

1. Create Service Connection to Azure
2. Import pipeline YAML from `pipelines/` directory
3. Configure pipeline variables
4. Run pipeline

## 🔐 Security Considerations

- Uses managed identities where possible
- Key Vault for secrets management
- Network security groups with least privilege
- Private endpoints for storage accounts
- Azure Bastion for secure administrative access
- Encryption at rest and in transit

## 📊 Monitoring

- Application Insights for AVD insights
- Log Analytics workspace for centralized logging
- Diagnostic settings on all resources
- Performance counters and session metrics

## 🧪 Testing

Both implementations support:
- Manual deployment for testing
- CI/CD pipelines for automation
- Multiple environments (dev, test, prod)

## 📝 Cost Optimization

- Use B-series VMs for dev/test
- Implement auto-shutdown schedules
- Start VM on Connect feature
- Right-size VMs based on workload
- Use Azure Hybrid Benefit

## 🔧 Troubleshooting

Common issues and solutions:

1. **Entra Join Failed**: Verify the VM has outbound connectivity to `login.microsoftonline.com` and `device.login.microsoftonline.com`. Check that the AADLoginForWindows extension is installed.
2. **FSLogix Issues**: Check storage account private endpoint connectivity and SMB share permissions. Verify the Entra group has `Storage File Data SMB Share Contributor` role.
3. **Network Connectivity**: Verify NSG rules allow outbound to `WindowsVirtualDesktop`, `AzureActiveDirectory`, and `AzureMonitor` service tags.
4. **Authentication**: Ensure the deploying identity has `Contributor` and `User Access Administrator` at the subscription scope.
5. **AVD Agent Not Registering**: Registration token may have expired. Redeploy to auto-generate a new token, or paste a fresh token from the Azure Portal.

## 📚 Additional Resources

- [Azure Virtual Desktop Documentation](https://docs.microsoft.com/azure/virtual-desktop/)
- [Bicep Documentation](https://docs.microsoft.com/azure/azure-resource-manager/bicep/)
- [Terraform Azure Provider](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)

## 📄 License

This project is licensed under the MIT License.

## 🤝 Contributing

Contributions are welcome! Please see [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines on how to get involved.

## 🔒 Security

If you discover a security vulnerability, please see [SECURITY.md](SECURITY.md) for responsible disclosure guidelines.
