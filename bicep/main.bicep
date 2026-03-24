targetScope = 'subscription'

metadata name = 'Azure Virtual Desktop Infrastructure'
metadata description = 'Complete AVD deployment with networking, storage, monitoring, and security'
metadata version = '1.0.0'

@description('The Azure region for Host Pool and control plane resources')
param location string = 'northeurope'

@description('The Azure region for Session Host VMs')
param sessionHostLocation string = 'israelcentral'

@description('Environment name (dev, test, prod)')
@allowed(['dev', 'test', 'prod'])
param environment string

@description('Workload identifier for naming')
param workloadName string = 'avd'

@description('Resource group configuration')
param resourceGroupConfig resourceGroupConfigType = {
  name: 'rg-${workloadName}-${environment}-${location}'
  tags: {
    Environment: environment
    Workload: 'AzureVirtualDesktop'
    ManagedBy: 'Bicep'

  }
}

@description('Network configuration')
param networkConfig networkConfigType

@description('AVD Host Pool configuration')
param hostPoolConfig hostPoolConfigType

@description('Session host VM configuration')
param sessionHostConfig sessionHostConfigType

@description('Storage account configuration for FSLogix')
param storageConfig storageConfigType = {
  sku: 'Premium_LRS'
  shareQuotaGB: 100
}

@description('Enable monitoring and diagnostics')
param enableMonitoring bool = true

@description('Enable Azure Bastion for secure access')
param enableBastion bool = false

@description('Enable Intune MDM enrollment for session hosts')
param enableIntuneEnrollment bool = true

@description('Enable Entra Join extension (disable to deploy VMs faster for testing)')
param enableEntraJoin bool = false

@description('Enable RBAC assignments')
param enableRbacAssignments bool = false

@description('Entra ID Group Object ID for RBAC assignments (e.g., Windows365 Provisioning Group)')
param assignmentGroupId string = ''

@description('Manual registration token override (leave empty to use auto-generated token)')
@secure()
param manualRegistrationToken string = ''

// User-defined types
@export()
type resourceGroupConfigType = {
  name: string
  tags: object
}

@export()
type networkConfigType = {
  vnetAddressPrefix: string
  subnetAddressPrefix: string
  bastionSubnetPrefix: string?
}

@export()
type hostPoolConfigType = {
  @description('Pooled or Personal')
  type: 'Pooled' | 'Personal'
  @description('Maximum session limit per host')
  maxSessionLimit: int
  @description('Load balancing algorithm')
  loadBalancerType: 'BreadthFirst' | 'DepthFirst'
  friendlyName: string
  validationEnvironment: bool
}

@export()
type sessionHostConfigType = {
  vmSize: string
  vmCount: int
  imageReference: {
    publisher: string
    offer: string
    sku: string
    version: string
  }
  adminUsername: string
  @secure()
  adminPassword: string
}

@export()
type storageConfigType = {
  sku: 'Premium_LRS' | 'Standard_LRS'
  shareQuotaGB: int
}



// Resource Group
resource rg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: resourceGroupConfig.name
  location: location
  tags: resourceGroupConfig.tags
}

// Key Vault Module
module keyVault 'modules/keyvault.bicep' = {
  scope: rg
  params: {
    location: location
    environment: environment
    workloadName: workloadName
    tags: resourceGroupConfig.tags
    vmAdminPassword: sessionHostConfig.adminPassword
  }
}

// Monitoring Module
module monitoring 'modules/monitoring.bicep' = if (enableMonitoring) {
  scope: rg
  params: {
    location: location
    environment: environment
    workloadName: workloadName
    tags: resourceGroupConfig.tags
  }
}

// Network Module
module network 'modules/network.bicep' = {
  scope: rg
  params: {
    location: sessionHostLocation
    environment: environment
    workloadName: workloadName
    vnetAddressPrefix: networkConfig.vnetAddressPrefix
    subnetAddressPrefix: networkConfig.subnetAddressPrefix
    bastionSubnetPrefix: networkConfig.?bastionSubnetPrefix
    enableBastion: enableBastion
    tags: resourceGroupConfig.tags
  }
}

// Storage Module for FSLogix
module storage 'modules/storage.bicep' = {
  scope: rg
  params: {
    location: sessionHostLocation
    environment: environment
    workloadName: workloadName
    sku: storageConfig.sku
    shareQuotaGB: storageConfig.shareQuotaGB
    subnetId: network.outputs.avdSubnetId
    tags: resourceGroupConfig.tags
  }
}

// AVD Host Pool Module
module hostPool 'modules/hostpool.bicep' = {
  scope: rg
  params: {
    location: location
    environment: environment
    workloadName: workloadName
    hostPoolType: hostPoolConfig.type
    maxSessionLimit: hostPoolConfig.maxSessionLimit
    loadBalancerType: hostPoolConfig.loadBalancerType
    friendlyName: hostPoolConfig.friendlyName
    validationEnvironment: hostPoolConfig.validationEnvironment
    logAnalyticsWorkspaceId: enableMonitoring ? monitoring!.outputs.workspaceId : ''
    tags: resourceGroupConfig.tags
  }
}

// Session Hosts Module
module sessionHosts 'modules/sessionhosts.bicep' = {
  scope: rg
  params: {
    location: sessionHostLocation
    environment: environment
    workloadName: workloadName
    vmSize: sessionHostConfig.vmSize
    vmCount: sessionHostConfig.vmCount
    imageReference: sessionHostConfig.imageReference
    subnetId: network.outputs.avdSubnetId
    hostPoolToken: !empty(manualRegistrationToken) ? manualRegistrationToken : hostPool.outputs.registrationToken
    adminUsername: sessionHostConfig.adminUsername
    adminPassword: sessionHostConfig.adminPassword
    enableIntuneEnrollment: enableIntuneEnrollment
    enableEntraJoin: enableEntraJoin
    storageAccountName: storage.outputs.storageAccountName
    fileShareName: storage.outputs.fileShareName
    tags: resourceGroupConfig.tags
  }
}

// RBAC Assignments Module
module rbacAssignments 'modules/rbac.bicep' = if (enableRbacAssignments && !empty(assignmentGroupId)) {
  scope: rg
  params: {
    hostPoolName: hostPool.outputs.hostPoolName
    appGroupId: hostPool.outputs.appGroupId
    assignmentGroupId: assignmentGroupId
  }
}

// Outputs
output resourceGroupName string = rg.name
output hostPoolName string = hostPool.outputs.hostPoolName
output workspaceName string = hostPool.outputs.workspaceName
output storageAccountName string = storage.outputs.storageAccountName
output vnetName string = network.outputs.vnetName
output keyVaultName string = keyVault.outputs.keyVaultName
@description('Log Analytics Workspace ID for monitoring')
output logAnalyticsWorkspaceId string = enableMonitoring ? monitoring!.outputs.workspaceId : ''
