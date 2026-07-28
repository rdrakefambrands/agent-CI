// Application Insights — workspace-based (classic AI is retired). Emits a
// connection string the API tier reads as APPLICATIONINSIGHTS_CONNECTION_STRING.

@description('Component name, e.g. appi-<app>-<stage>.')
param name string

@description('Azure region.')
param location string

@description('Resource ID of the Log Analytics workspace to back this component.')
param workspaceId string

@description('Resource tags.')
param tags object = {}

resource component 'Microsoft.Insights/components@2020-02-02' = {
  name: name
  location: location
  tags: tags
  kind: 'web'
  properties: {
    Application_Type: 'web'
    WorkspaceResourceId: workspaceId
    IngestionMode: 'LogAnalytics'
    publicNetworkAccessForIngestion: 'Enabled'
    publicNetworkAccessForQuery: 'Enabled'
  }
}

output id string = component.id
output connectionString string = component.properties.ConnectionString
