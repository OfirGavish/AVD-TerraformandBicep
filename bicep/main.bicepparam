using './main.bicep'

// Location and Environment
param location = 'northeurope'  // Host Pool location
param sessionHostLocation = 'israelcentral'  // Session Hosts location
param environment = 'dev'
param workloadName = 'avd'

// Network Configuration
param networkConfig = {
  vnetAddressPrefix: '10.0.0.0/16'
  subnetAddressPrefix: '10.0.1.0/24'
  bastionSubnetPrefix: '10.0.255.0/26'
}

// AVD Host Pool Configuration
param hostPoolConfig = {
  type: 'Pooled'
  maxSessionLimit: 10
  loadBalancerType: 'BreadthFirst'
  friendlyName: 'Development AVD Pool'
  validationEnvironment: false
}

// Session Host Configuration
param sessionHostConfig = {
  vmSize: 'Standard_D4s_v5'
  vmCount: 2
  imageReference: {
    publisher: 'MicrosoftWindowsDesktop'
    offer: 'office-365'
    sku: 'win11-23h2-avd-m365'
    version: 'latest'
  }
  adminUsername: 'avdadmin'
  adminPassword: readEnvironmentVariable('AVD_ADMIN_PASSWORD', '')  // Set AVD_ADMIN_PASSWORD environment variable before deployment
}

// Storage Configuration
param storageConfig = {
  sku: 'Premium_LRS'
  shareQuotaGB: 100
}

// Entra Join and Intune Configuration
param enableIntuneEnrollment = true
param enableEntraJoin = true

// Manual Host Pool Registration Token (leave empty to auto-generate; only set if you need to override)
param manualRegistrationToken = ''

// RBAC Assignment - Set your Entra ID Group Object ID here
param assignmentGroupId = '' // Your Entra ID group Object ID for AVD user assignments

// Features
param enableMonitoring = true
param enableBastion = false
