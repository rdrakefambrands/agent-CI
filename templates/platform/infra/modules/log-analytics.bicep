// Log Analytics workspace — the logging backbone for App Insights and the
// Container Apps environment. One per app-stage (kept isolated so staging
// noise never lands in the prod workspace).

@description('Workspace name, e.g. law-<app>-<stage>.')
param name string

@description('Azure region.')
param location string

@description('Resource tags applied to every resource in the stack.')
param tags object = {}

@description('Retention in days. 30 is the free-tier default and enough for app telemetry.')
@minValue(30)
@maxValue(730)
param retentionInDays int = 30

resource workspace 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: name
  location: location
  tags: tags
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: retentionInDays
    features: {
      enableLogAccessUsingOnlyResourcePermissions: true
    }
  }
}

output id string = workspace.id
output customerId string = workspace.properties.customerId
