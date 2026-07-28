// Shared, once-per-app resources — deployed ONCE and reused by every stage.
// Currently just the Container Registry: one registry per app holds images for
// both staging and prod (tagged / separate repos per stage), which is cheaper
// and simpler than a registry per stage.
//
// Deploy this before main.bicep:
//   az deployment group create -g <rg> -f shared.bicep -p appName=<app>

targetScope = 'resourceGroup'

@description('App slug, lowercase alphanumeric, e.g. "sampletracker".')
@minLength(2)
@maxLength(40)
param appName string

@description('Azure region.')
param location string = resourceGroup().location

@description('Resource tags.')
param tags object = {
  app: appName
  managedBy: 'agent-ci-platform'
}

// ACR name: alphanumeric only, 5-50 chars, globally unique. Strip non-alnum
// from the app slug and add a short uniqueness suffix.
var acrName = toLower('${replace(appName, '-', '')}acr${substring(uniqueString(resourceGroup().id), 0, 6)}')

resource acr 'Microsoft.ContainerRegistry/registries@2023-11-01-preview' = {
  name: acrName
  location: location
  tags: tags
  sku: {
    name: 'Basic'
  }
  properties: {
    // Admin user OFF — pulls go through managed identity + AcrPull role
    // (see main.bicep). This is the hardened default; Heimdall's ACR still
    // has admin enabled, which we deliberately drop here.
    adminUserEnabled: false
  }
}

output acrName string = acr.name
output acrLoginServer string = acr.properties.loginServer
output acrId string = acr.id
