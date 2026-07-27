using '../main.bicep'

// Staging stage. Placeholders wrapped in {{...}} are substituted by `init`
// (or fill them in by hand). acrName/acrLoginServer come from shared.bicep.

param appName = '{{APP_NAME}}'
param stage = 'staging'
param location = 'eastus'
param swaLocation = 'eastus2'
param acrName = '{{ACR_NAME}}'
param acrLoginServer = '{{ACR_LOGIN_SERVER}}'
// First deploy uses the default quickstart image; CI pushes the real one after.
param image = 'mcr.microsoft.com/k8se/quickstart:latest'
param apiTargetPort = 3001

// App-specific secrets beyond the standard AuthN contract, e.g.:
// param appSecretMappings = [
//   { envVar: 'OPENAI_API_KEY', kvSecretName: 'openai-api-key' }
// ]
param appSecretMappings = []
