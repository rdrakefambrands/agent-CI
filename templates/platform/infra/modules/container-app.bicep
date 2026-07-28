// Container App — the API tier. Pulls its image from ACR and its secrets from
// Key Vault, both via the shared user-assigned identity (no admin creds, no
// secret literals in config). Env vars split into plain values and KV-backed
// secretRefs built from the standard secret-name contract.

@description('Container App name, e.g. ca-<app>-api-<stage>.')
param name string

@description('Azure region.')
param location string

@description('Resource tags.')
param tags object = {}

@description('Resource ID of the Container Apps managed environment.')
param environmentId string

@description('Resource ID of the user-assigned identity used for ACR pull + KV read.')
param userAssignedIdentityId string

@description('Fully-qualified container image, e.g. myacr.azurecr.io/app-api:latest.')
param image string

@description('ACR login server, e.g. myacr.azurecr.io.')
param acrLoginServer string

@description('Key Vault URI (https://<vault>.vault.azure.net/) for secret references.')
param keyVaultUri string

@description('''
KV-backed secrets. Each item maps an env var to a Key Vault secret name:
  [{ envVar: 'SUPABASE_URL', kvSecretName: 'supabase-url' }, ...]
The Container App secret name is derived from kvSecretName (lower-cased).
''')
param secretMappings array = []

@description('Non-secret env vars: [{ name: ..., value: ... }].')
param plainEnv array = []

@description('Container ingress target port.')
param targetPort int = 3001

@description('Ingress exposed externally (public) or internal-only.')
param externalIngress bool = true

@minValue(0)
param minReplicas int = 1
@minValue(1)
param maxReplicas int = 3
param cpu string = '0.5'
param memory string = '1.0Gi'

// Container App secret names must be lowercase alphanumeric + '-'. The KV
// contract uses names like AZURE-AD-CLIENT-SECRET, so lower-case for the
// in-app secret name while keeping the KV secret name verbatim in the URL.
var secrets = [
  for m in secretMappings: {
    name: toLower(m.kvSecretName)
    keyVaultUrl: '${keyVaultUri}secrets/${m.kvSecretName}'
    identity: userAssignedIdentityId
  }
]

var secretEnv = [
  for m in secretMappings: {
    name: m.envVar
    secretRef: toLower(m.kvSecretName)
  }
]

resource app 'Microsoft.App/containerApps@2024-03-01' = {
  name: name
  location: location
  tags: tags
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${userAssignedIdentityId}': {}
    }
  }
  properties: {
    environmentId: environmentId
    configuration: {
      activeRevisionsMode: 'Single'
      ingress: {
        external: externalIngress
        targetPort: targetPort
        transport: 'auto'
        allowInsecure: false
      }
      registries: [
        {
          server: acrLoginServer
          identity: userAssignedIdentityId
        }
      ]
      secrets: secrets
    }
    template: {
      containers: [
        {
          name: 'api'
          image: image
          resources: {
            cpu: json(cpu)
            memory: memory
          }
          env: concat(plainEnv, secretEnv)
        }
      ]
      scale: {
        minReplicas: minReplicas
        maxReplicas: maxReplicas
      }
    }
  }
}

output fqdn string = app.properties.configuration.ingress.fqdn
output name string = app.name
