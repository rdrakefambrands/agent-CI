using '../main.bicep'

// Production stage. Placeholders wrapped in {{...}} are substituted by `init`
// (or fill them in by hand). acrName/acrLoginServer come from shared.bicep.

param appName = '{{APP_NAME}}'
param stage = 'prod'
param location = 'eastus'
param swaLocation = 'eastus2'
param acrName = '{{ACR_NAME}}'
param acrLoginServer = '{{ACR_LOGIN_SERVER}}'
param image = 'mcr.microsoft.com/k8se/quickstart:latest'
param apiTargetPort = 3001

param appSecretMappings = []
