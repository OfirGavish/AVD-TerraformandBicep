targetScope = 'resourceGroup'

@description('Host Pool name')
param hostPoolName string

@description('Application Group resource ID')
param appGroupId string

@description('Entra ID Group Object ID for assignments')
param assignmentGroupId string

// Get reference to existing host pool
resource hostPool 'Microsoft.DesktopVirtualization/hostPools@2024-04-03' existing = {
  name: hostPoolName
}

// Get reference to application group by parsing the resource ID
resource appGroup 'Microsoft.DesktopVirtualization/applicationGroups@2024-04-03' existing = {
  name: last(split(appGroupId, '/'))
}

// Assign Desktop Virtualization User role to the group on the Application Group
resource desktopVirtualizationUserAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  scope: appGroup
  name: guid(appGroupId, assignmentGroupId, 'Desktop Virtualization User')
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '1d18fff3-a72a-46b5-b4a9-0b38a3cd7e63') // Desktop Virtualization User
    principalId: assignmentGroupId
    principalType: 'Group'
  }
}

// Assign Virtual Machine User Login role to the group (for Entra joined VMs)
resource vmUserLoginAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(resourceGroup().id, assignmentGroupId, 'Virtual Machine User Login')
  scope: resourceGroup()
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'fb879df8-f326-4884-b1cf-06f3ad86be52') // Virtual Machine User Login
    principalId: assignmentGroupId
    principalType: 'Group'
  }
}

// Assign Desktop Virtualization Power On Off Contributor (for Start VM on Connect)
resource powerOnOffAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  scope: hostPool
  name: guid(hostPool.id, assignmentGroupId, 'Desktop Virtualization Power On Off Contributor')
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '40c5ff49-9181-41f8-ae61-143b0e78555e') // Desktop Virtualization Power On Off Contributor
    principalId: assignmentGroupId
    principalType: 'Group'
  }
}

output desktopVirtualizationUserAssignmentId string = desktopVirtualizationUserAssignment.id
output vmUserLoginAssignmentId string = vmUserLoginAssignment.id
output powerOnOffAssignmentId string = powerOnOffAssignment.id
