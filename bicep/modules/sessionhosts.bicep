targetScope = 'resourceGroup'

@description('The Azure region')
param location string

@description('Environment name')
param environment string

@description('Workload name')
param workloadName string

@description('VM size for session hosts')
param vmSize string

@description('Number of VMs to deploy')
param vmCount int

@description('Image reference for VMs')
param imageReference object

@description('Subnet ID for VMs')
param subnetId string

@description('Host pool registration token')
@secure()
param hostPoolToken string

@description('Admin username')
param adminUsername string

@description('Admin password')
@secure()
param adminPassword string

@description('Enable Intune MDM enrollment')
param enableIntuneEnrollment bool = true

@description('Enable Entra Join extension')
param enableEntraJoin bool = true

@description('Storage account name for FSLogix')
param storageAccountName string

@description('File share name for FSLogix')
param fileShareName string

@description('Resource tags')
param tags object

var vmNamePrefix = 'vm${workloadName}${environment}v2'
var nicNamePrefix = 'nic-${workloadName}-${environment}'
var pipNamePrefix = 'pip-${workloadName}-${environment}'

// Public IPs for outbound connectivity (needed for Entra join)
resource publicIps 'Microsoft.Network/publicIPAddresses@2023-11-01' = [for i in range(0, vmCount): {
  name: '${pipNamePrefix}-${i}'
  location: location
  tags: tags
  sku: {
    name: 'Standard'
  }
  properties: {
    publicIPAllocationMethod: 'Static'
  }
}]

// Network Interfaces
resource nics 'Microsoft.Network/networkInterfaces@2023-11-01' = [for i in range(0, vmCount): {
  name: '${nicNamePrefix}-${i}'
  location: location
  tags: tags
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          subnet: {
            id: subnetId
          }
          privateIPAllocationMethod: 'Dynamic'
          publicIPAddress: {
            id: publicIps[i].id
          }
        }
      }
    ]
  }
}]

// Virtual Machines
resource vms 'Microsoft.Compute/virtualMachines@2024-03-01' = [for i in range(0, vmCount): {
  name: '${vmNamePrefix}${i}'
  location: location
  tags: tags
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    hardwareProfile: {
      vmSize: vmSize
    }
    osProfile: {
      computerName: '${vmNamePrefix}${i}'
      adminUsername: adminUsername
      adminPassword: adminPassword
      windowsConfiguration: {
        enableAutomaticUpdates: true
        patchSettings: {
          patchMode: 'AutomaticByOS'
        }
      }
    }
    storageProfile: {
      imageReference: imageReference
      osDisk: {
        createOption: 'FromImage'
        managedDisk: {
          storageAccountType: 'Premium_LRS'
        }
        deleteOption: 'Delete'
      }
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: nics[i].id
          properties: {
            deleteOption: 'Delete'
          }
        }
      ]
    }
    diagnosticsProfile: {
      bootDiagnostics: {
        enabled: true
      }
    }
    licenseType: 'Windows_Client'
  }
}]

// Domain Join Extension
resource entraJoin 'Microsoft.Compute/virtualMachines/extensions@2024-03-01' = [for i in range(0, vmCount): if (enableEntraJoin) {
  parent: vms[i]
  name: 'AADLoginForWindows'
  location: location
  properties: {
    publisher: 'Microsoft.Azure.ActiveDirectory'
    type: 'AADLoginForWindows'
    typeHandlerVersion: '1.0'
    autoUpgradeMinorVersion: true
    settings: enableIntuneEnrollment ? {
      mdmId: '0000000a-0000-0000-c000-000000000000'
    } : {}
  }
}]

// AVD Agent Extension - using CustomScriptExtension for reliable registration
resource avdAgent 'Microsoft.Compute/virtualMachines/extensions@2024-03-01' = [for i in range(0, vmCount): {
  parent: vms[i]
  name: 'AddSessionHost'
  location: location
  properties: {
    publisher: 'Microsoft.Compute'
    type: 'CustomScriptExtension'
    typeHandlerVersion: '1.10'
    autoUpgradeMinorVersion: true
    settings: {
      commandToExecute: 'powershell.exe -ExecutionPolicy Unrestricted -Command "& { [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String((Get-Content -Path \'C:\\\\AzureData\\\\CustomData.bin\' -Raw))) | Invoke-Expression }"'
    }
    protectedSettings: {
      commandToExecute: 'powershell.exe -ExecutionPolicy Unrestricted -EncodedCommand ${base64(format('''
$token = "{0}"
$ErrorActionPreference = "Stop"

# Download AVD Agent
$agentUrl = "https://query.prod.cms.rt.microsoft.com/cms/api/am/binary/RWrmXv"
$bootLoaderUrl = "https://query.prod.cms.rt.microsoft.com/cms/api/am/binary/RWrxrH"
$agentPath = "C:\\Temp\\AVDAgent.msi"
$bootLoaderPath = "C:\\Temp\\AVDBootLoader.msi"

New-Item -ItemType Directory -Path "C:\\Temp" -Force | Out-Null

Write-Host "Downloading AVD Agent..."
Invoke-WebRequest -Uri $agentUrl -OutFile $agentPath -UseBasicParsing
Write-Host "Downloading AVD BootLoader..."
Invoke-WebRequest -Uri $bootLoaderUrl -OutFile $bootLoaderPath -UseBasicParsing

# Install RD Infra Agent
Write-Host "Installing RD Infra Agent with registration token..."
Start-Process msiexec.exe -ArgumentList "/i `"$agentPath`" /quiet /qn /norestart REGISTRATIONTOKEN=`"$token`"" -Wait -NoNewWindow

# Install RD Agent BootLoader
Write-Host "Installing RD Agent BootLoader..."
Start-Process msiexec.exe -ArgumentList "/i `"$bootLoaderPath`" /quiet /qn /norestart" -Wait -NoNewWindow

# Start the service
Write-Host "Starting RDAgentBootLoader service..."
Start-Service RDAgentBootLoader -ErrorAction SilentlyContinue

# Wait and verify
Start-Sleep -Seconds 30
$state = Get-ItemProperty "HKLM:\\SOFTWARE\\Microsoft\\RDInfraAgent\\AVDAgentProvisioning" -Name AVDAgentProvisioningState -ErrorAction SilentlyContinue
Write-Host "AVD Agent Provisioning State: $($state.AVDAgentProvisioningState)"

if ($state.AVDAgentProvisioningState -eq "Running" -or $state.AVDAgentProvisioningState -eq "Completed") {{
    Write-Host "AVD Agent successfully installed and provisioning started!"
}} else {{
    Write-Warning "AVD Agent provisioning state is $($state.AVDAgentProvisioningState). Manual verification may be needed."
}}
''', hostPoolToken))}'
    }
  }
  dependsOn: enableEntraJoin ? [
    entraJoin[i]
  ] : []
}]

// FSLogix Configuration Extension
resource fslogixConfig 'Microsoft.Compute/virtualMachines/extensions@2024-03-01' = [for i in range(0, vmCount): {
  parent: vms[i]
  name: 'ConfigureFSLogix'
  location: location
  properties: {
    publisher: 'Microsoft.Compute'
    type: 'CustomScriptExtension'
    typeHandlerVersion: '1.10'
    autoUpgradeMinorVersion: true
    settings: {
      commandToExecute: 'powershell.exe -ExecutionPolicy Unrestricted -Command "New-Item -Path \'HKLM:\\SOFTWARE\\FSLogix\\Profiles\' -Force; Set-ItemProperty -Path \'HKLM:\\SOFTWARE\\FSLogix\\Profiles\' -Name \'Enabled\' -Value 1 -Type DWord; Set-ItemProperty -Path \'HKLM:\\SOFTWARE\\FSLogix\\Profiles\' -Name \'VHDLocations\' -Value \'\\\\${storageAccountName}.file.core.windows.net\\${fileShareName}\' -Type MultiString"'
    }
  }
  dependsOn: [
    avdAgent[i]
  ]
}]

// Outputs
output vmNames array = [for i in range(0, vmCount): vms[i].name]
output vmIds array = [for i in range(0, vmCount): vms[i].id]
