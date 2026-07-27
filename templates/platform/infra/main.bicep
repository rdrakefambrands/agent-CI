// Per-stage app stack — the standard FamBrands backend for ONE stage
// (staging or prod). Run once per stage into the same resource group:
//
//   az deployment group create -g <rg> -f main.bicep -p @params/staging.bicepparam
//   az deployment group create -g <rg> -f main.bicep -p @params/prod.bicepparam
//
// Prerequisite: shared.bicep has been deployed once (creates the ACR that both
// stages share). Pass its outputs as acrName / acrLoginServer.
//
// Composes: Log Analytics + App Insights + Key Vault (RBAC) + user-assigned
// identity + Container Apps env + Container App (API) + Static Web App (web).
// Secret VALUES are set post-deploy (CI or `az keyvault secret set`).

targetScope = 'resourceGroup'

// ── Inputs ──────────────────────────────────────────────────────────────────
@description('App slug, lowercase alphanumeric, e.g. "sampletracker".')
@minLength(2)
@maxLength(40)
param appName string

@description('Deployment stage.')
@allowed([
  'staging'
  'prod'
])
param stage string

@description('Azure region for the compute/data tier.')
param location string = resourceGroup().location

@description('Region for the Static Web App (limited set — default eastus2).')
param swaLocation string = 'eastus2'

@description('Name of the shared ACR (output of shared.bicep).')
param acrName string

@description('Login server of the shared ACR (output of shared.bicep).')
param acrLoginServer string

@description('API container image, e.g. <acr>.azurecr.io/<app>-api:latest. Use a placeholder image on first deploy, then let CI push the real one.')
param image string = 'mcr.microsoft.com/k8se/quickstart:latest'

@description('API ingress target port.')
param apiTargetPort int = 3001

@description('''
App-specific KV-backed secrets appended to the standard contract:
  [{ envVar: 'OPENAI_API_KEY', kvSecretName: 'openai-api-key' }, ...]
''')
param appSecretMappings array = []

@description('Extra non-secret env vars for the API: [{ name:.., value:.. }].')
param extraPlainEnv array = []

// ── Derived ─────────────────────────────────────────────────────────────────
var isProd = stage == 'prod'
var tags = {
  app: appName
  stage: stage
  managedBy: 'agent-ci-platform'
}

// Resource names — de-personalized, deterministic, stage-scoped.
var lawName = 'law-${appName}-${stage}'
var appiName = 'appi-${appName}-${stage}'
var kvName = take('kv-${appName}-${stage}-${substring(uniqueString(resourceGroup().id, stage), 0, 4)}', 24)
var identityName = 'id-${appName}-${stage}'
var caeName = 'cae-${appName}-${stage}'
var apiName = 'ca-${appName}-api-${stage}'
var swaName = 'swa-${appName}-${stage}'

// The standard AuthN secret contract (RBAC deferred — no role secrets yet).
// env-var name → KV secret name (KV names are dash-cased; the AAD secret keeps
// its historical upper-case name to match the existing FamBrands vaults).
var standardSecretMappings = [
  { envVar: 'SUPABASE_URL', kvSecretName: 'supabase-url' }
  { envVar: 'SUPABASE_SERVICE_ROLE_KEY', kvSecretName: 'supabase-service-role-key' }
  { envVar: 'JWT_SECRET', kvSecretName: 'jwt-secret' }
  { envVar: 'AZURE_AD_CLIENT_SECRET', kvSecretName: 'AZURE-AD-CLIENT-SECRET' }
]
var allSecretMappings = concat(standardSecretMappings, appSecretMappings)

// Built-in role: AcrPull.
var acrPullRoleId = '7f951dda-4ed3-4680-a7ca-43fe172d538d'

// ── Modules ─────────────────────────────────────────────────────────────────
module law './modules/log-analytics.bicep' = {
  name: 'law'
  params: {
    name: lawName
    location: location
    tags: tags
  }
}

module appi './modules/app-insights.bicep' = {
  name: 'appi'
  params: {
    name: appiName
    location: location
    workspaceId: law.outputs.id
    tags: tags
  }
}

module identity './modules/identity.bicep' = {
  name: 'identity'
  params: {
    name: identityName
    location: location
    tags: tags
  }
}

module kv './modules/key-vault.bicep' = {
  name: 'kv'
  params: {
    name: kvName
    location: location
    tags: tags
    workloadPrincipalId: identity.outputs.principalId
  }
}

// Grant the app identity pull rights on the shared ACR.
resource acr 'Microsoft.ContainerRegistry/registries@2023-11-01-preview' existing = {
  name: acrName
}

resource acrPull 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  // Name must be computable at deploy start, so key off the identity NAME
  // (a compile-time var) rather than its runtime principalId.
  name: guid(acr.id, identityName, acrPullRoleId)
  scope: acr
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', acrPullRoleId)
    principalId: identity.outputs.principalId
    principalType: 'ServicePrincipal'
  }
}

// Container Apps managed environment (classic binding needs the workspace key).
resource lawKeys 'Microsoft.OperationalInsights/workspaces@2023-09-01' existing = {
  name: lawName
}

resource cae 'Microsoft.App/managedEnvironments@2024-03-01' = {
  name: caeName
  location: location
  tags: tags
  properties: {
    appLogsConfiguration: {
      destination: 'log-analytics'
      logAnalyticsConfiguration: {
        customerId: law.outputs.customerId
        sharedKey: lawKeys.listKeys().primarySharedKey
      }
    }
  }
}

module api './modules/container-app.bicep' = {
  name: 'api'
  params: {
    name: apiName
    location: location
    tags: tags
    environmentId: cae.id
    userAssignedIdentityId: identity.outputs.id
    image: image
    acrLoginServer: acrLoginServer
    keyVaultUri: kv.outputs.uri
    secretMappings: allSecretMappings
    targetPort: apiTargetPort
    minReplicas: isProd ? 1 : 0
    maxReplicas: isProd ? 5 : 2
    plainEnv: concat([
      { name: 'NODE_ENV', value: isProd ? 'production' : 'staging' }
      { name: 'STAGE', value: stage }
      // Shared-Supabase discriminator: the API's staging-filter helper reads
      // this to scope every user-facing query to prod vs staged data.
      { name: 'STAGING_MODE', value: isProd ? 'false' : 'true' }
      { name: 'APPLICATIONINSIGHTS_CONNECTION_STRING', value: appi.outputs.connectionString }
      { name: 'AZURE_CLIENT_ID', value: identity.outputs.clientId }
    ], extraPlainEnv)
  }
  dependsOn: [
    acrPull
  ]
}

module web './modules/static-web-app.bicep' = {
  name: 'web'
  params: {
    name: swaName
    location: swaLocation
    tags: tags
    sku: isProd ? 'Standard' : 'Free'
  }
}

// ── Outputs ─────────────────────────────────────────────────────────────────
output apiFqdn string = api.outputs.fqdn
output webHostname string = web.outputs.defaultHostname
output keyVaultName string = kv.outputs.name
output keyVaultUri string = kv.outputs.uri
output identityPrincipalId string = identity.outputs.principalId
output identityClientId string = identity.outputs.clientId
output appInsightsConnectionString string = appi.outputs.connectionString
