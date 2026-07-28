// User-assigned managed identity — the single runtime identity for an app-stage.
//
// Why user-assigned (not system-assigned): it exists before the compute that
// uses it, so KV/ACR role assignments can be created in the same deployment
// without a chicken-and-egg ordering problem, and it survives a container-app
// replace. The Container App and any workers share this one identity.

@description('Identity name, e.g. id-<app>-<stage>.')
param name string

@description('Azure region.')
param location string

@description('Resource tags.')
param tags object = {}

resource uami 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = {
  name: name
  location: location
  tags: tags
}

output id string = uami.id
output clientId string = uami.properties.clientId
output principalId string = uami.properties.principalId
