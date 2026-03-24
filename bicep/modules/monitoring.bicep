targetScope = 'resourceGroup'

@description('The Azure region')
param location string

@description('Environment name')
param environment string

@description('Workload name')
param workloadName string

@description('Resource tags')
param tags object

var workspaceName = 'log-${workloadName}-${environment}-${location}'
var appInsightsName = 'appi-${workloadName}-${environment}-${location}'

// Log Analytics Workspace
resource logAnalytics 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: workspaceName
  location: location
  tags: tags
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: 30
    features: {
      enableLogAccessUsingOnlyResourcePermissions: true
    }
    publicNetworkAccessForIngestion: 'Enabled'
    publicNetworkAccessForQuery: 'Enabled'
  }
}

// Application Insights for AVD Insights
resource appInsights 'Microsoft.Insights/components@2020-02-02' = {
  name: appInsightsName
  location: location
  tags: tags
  kind: 'web'
  properties: {
    Application_Type: 'web'
    WorkspaceResourceId: logAnalytics.id
    publicNetworkAccessForIngestion: 'Enabled'
    publicNetworkAccessForQuery: 'Enabled'
  }
}

// AVD Insights Workbook
resource avdWorkbook 'Microsoft.Insights/workbooks@2023-06-01' = {
  name: guid('avd-workbook-${workloadName}-${environment}')
  location: location
  tags: tags
  kind: 'shared'
  properties: {
    displayName: 'AVD Insights - ${environment}'
    category: 'workbook'
    serializedData: loadTextContent('../templates/avd-insights-workbook.json')
    sourceId: logAnalytics.id
  }
}

// Outputs
output workspaceId string = logAnalytics.id
output workspaceName string = logAnalytics.name
output appInsightsId string = appInsights.id
output appInsightsInstrumentationKey string = appInsights.properties.InstrumentationKey
output workbookId string = avdWorkbook.id
