targetScope = 'resourceGroup'

@description('The Azure region')
param location string

@description('Environment name')
param environment string

@description('Workload name')
param workloadName string

@description('Host pool type')
@allowed(['Pooled', 'Personal'])
param hostPoolType string

@description('Maximum session limit')
param maxSessionLimit int

@description('Load balancer type')
@allowed(['BreadthFirst', 'DepthFirst'])
param loadBalancerType string

@description('Friendly name for the host pool')
param friendlyName string

@description('Is validation environment')
param validationEnvironment bool

@description('Log Analytics workspace ID (optional)')
param logAnalyticsWorkspaceId string = ''

@description('Resource tags')
param tags object
@description('Host pool registration token expiration time')
param hostPoolExpirationTime string = dateTimeAdd(utcNow(), 'PT2H')
var hostPoolName = 'vdpool-${workloadName}-${environment}-${location}'
var workspaceName = 'vdws-${workloadName}-${environment}-${location}'
var appGroupName = 'vdag-${workloadName}-${environment}-${location}'

// AVD Host Pool
resource hostPool 'Microsoft.DesktopVirtualization/hostPools@2024-04-03' = {
  name: hostPoolName
  location: location
  tags: tags
  properties: {
    hostPoolType: hostPoolType
    maxSessionLimit: maxSessionLimit
    loadBalancerType: loadBalancerType
    friendlyName: friendlyName
    validationEnvironment: validationEnvironment
    preferredAppGroupType: 'Desktop'
    registrationInfo: {
      expirationTime: hostPoolExpirationTime
      registrationTokenOperation: 'Update'
    }
    startVMOnConnect: true
    customRdpProperty: 'drivestoredirect:s:*;audiomode:i:0;videoplaybackmode:i:1;redirectclipboard:i:1;redirectprinters:i:1;devicestoredirect:s:*;redirectcomports:i:1;redirectsmartcards:i:1;usbdevicestoredirect:s:*;enablecredsspsupport:i:1;use multimon:i:1;'
  }
}

// Application Group
resource appGroup 'Microsoft.DesktopVirtualization/applicationGroups@2024-04-03' = {
  name: appGroupName
  location: location
  tags: tags
  properties: {
    hostPoolArmPath: hostPool.id
    friendlyName: 'Desktop Application Group'
    applicationGroupType: 'Desktop'
  }
}

// AVD Workspace
resource workspace 'Microsoft.DesktopVirtualization/workspaces@2024-04-03' = {
  name: workspaceName
  location: location
  tags: tags
  properties: {
    friendlyName: friendlyName
    applicationGroupReferences: [
      appGroup.id
    ]
  }
}

// Diagnostic Settings
resource diagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = if (!empty(logAnalyticsWorkspaceId)) {
  scope: hostPool
  name: 'diag-${hostPoolName}'
  properties: {
    workspaceId: logAnalyticsWorkspaceId
    logs: [
      {
        category: 'Checkpoint'
        enabled: true
      }
      {
        category: 'Error'
        enabled: true
      }
      {
        category: 'Management'
        enabled: true
      }
      {
        category: 'Connection'
        enabled: true
      }
      {
        category: 'HostRegistration'
        enabled: true
      }
    ]
  }
}

// Outputs
output hostPoolId string = hostPool.id
output hostPoolName string = hostPool.name
output workspaceId string = workspace.id
output workspaceName string = workspace.name
output appGroupId string = appGroup.id
output registrationToken string = hostPool.properties.registrationInfo.?token ?? 'PLACEHOLDER-RUN-AZUP-AGAIN'
