<#
.SYNOPSIS
    Deploy Azure Virtual Desktop infrastructure using Bicep

.DESCRIPTION
    This script deploys the complete AVD infrastructure to Azure using Bicep templates

.PARAMETER Location
    Azure region for deployment (default: eastus)

.PARAMETER Environment
    Environment name: dev, test, or prod (default: dev)

.PARAMETER SubscriptionId
    Azure subscription ID (optional - uses current subscription if not specified)

.PARAMETER ResourceGroupName
    Resource group name (optional - generated from parameters if not specified)

.PARAMETER WhatIf
    Run deployment in validation mode without making changes

.EXAMPLE
    .\deploy.ps1 -Location "eastus" -Environment "dev"

.EXAMPLE
    .\deploy.ps1 -Location "westus2" -Environment "prod" -WhatIf
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory=$false)]
    [string]$Location = "eastus",

    [Parameter(Mandatory=$false)]
    [ValidateSet("dev", "test", "prod")]
    [string]$Environment = "dev",

    [Parameter(Mandatory=$false)]
    [string]$SubscriptionId,

    [Parameter(Mandatory=$false)]
    [string]$ResourceGroupName,

    [Parameter(Mandatory=$false)]
    [switch]$WhatIf
)

# Error handling
$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Azure Virtual Desktop Deployment Script" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Check Azure CLI installation
Write-Host "Checking prerequisites..." -ForegroundColor Yellow
try {
    $azVersion = az version --output json | ConvertFrom-Json
    Write-Host "✓ Azure CLI version: $($azVersion.'azure-cli')" -ForegroundColor Green
} catch {
    Write-Error "Azure CLI is not installed. Please install from https://aka.ms/installazurecliwindows"
    exit 1
}

# Check Bicep installation
try {
    $bicepVersion = az bicep version
    Write-Host "✓ Bicep version: $bicepVersion" -ForegroundColor Green
} catch {
    Write-Host "Installing Bicep..." -ForegroundColor Yellow
    az bicep install
}

# Login and set subscription
Write-Host "`nChecking Azure authentication..." -ForegroundColor Yellow
$account = az account show 2>$null | ConvertFrom-Json
if (-not $account) {
    Write-Host "Not logged in. Initiating login..." -ForegroundColor Yellow
    az login
    $account = az account show | ConvertFrom-Json
}

Write-Host "✓ Logged in as: $($account.user.name)" -ForegroundColor Green
Write-Host "  Current subscription: $($account.name)" -ForegroundColor Gray

if ($SubscriptionId) {
    Write-Host "`nSwitching to subscription: $SubscriptionId" -ForegroundColor Yellow
    az account set --subscription $SubscriptionId
    $account = az account show | ConvertFrom-Json
    Write-Host "✓ Using subscription: $($account.name)" -ForegroundColor Green
}

# Validate parameters file exists
$parametersFile = Join-Path $PSScriptRoot "main.bicepparam"
if (-not (Test-Path $parametersFile)) {
    Write-Error "Parameters file not found: $parametersFile"
    exit 1
}

# Determine deployment name
$deploymentName = "avd-deployment-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
$templateFile = Join-Path $PSScriptRoot "main.bicep"

Write-Host "`nDeployment Configuration:" -ForegroundColor Yellow
Write-Host "  Template: $templateFile" -ForegroundColor Gray
Write-Host "  Parameters: $parametersFile" -ForegroundColor Gray
Write-Host "  Location: $Location" -ForegroundColor Gray
Write-Host "  Environment: $Environment" -ForegroundColor Gray
Write-Host "  Deployment Name: $deploymentName" -ForegroundColor Gray

# Build deployment command
$deployCmd = @(
    "deployment", "sub", "create",
    "--name", $deploymentName,
    "--location", $Location,
    "--template-file", $templateFile,
    "--parameters", $parametersFile,
    "--parameters", "location=$Location",
    "--parameters", "environment=$Environment"
)

if ($WhatIf) {
    Write-Host "`n🔍 Running WHAT-IF analysis..." -ForegroundColor Cyan
    $deployCmd += "--what-if"
} else {
    Write-Host "`n🚀 Starting deployment..." -ForegroundColor Cyan
    Write-Host "This may take 15-30 minutes..." -ForegroundColor Yellow
}

# Execute deployment
try {
    $result = az @deployCmd --output json | ConvertFrom-Json
    
    if ($WhatIf) {
        Write-Host "`n✓ What-if analysis completed successfully" -ForegroundColor Green
    } else {
        Write-Host "`n✓ Deployment completed successfully!" -ForegroundColor Green
        Write-Host "`nDeployment Outputs:" -ForegroundColor Yellow
        $result.properties.outputs.PSObject.Properties | ForEach-Object {
            Write-Host "  $($_.Name): $($_.Value.value)" -ForegroundColor Gray
        }
        
        # Display Azure Portal link
        $resourceGroupName = $result.properties.outputs.resourceGroupName.value
        $portalUrl = "https://portal.azure.com/#@/resource/subscriptions/$($account.id)/resourceGroups/$resourceGroupName/overview"
        Write-Host "`n🌐 View in Azure Portal:" -ForegroundColor Cyan
        Write-Host "  $portalUrl" -ForegroundColor Blue
    }
} catch {
    Write-Error "Deployment failed: $_"
    exit 1
}

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "Deployment script completed" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
