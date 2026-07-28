// Static Web App — the React/Vite frontend tier. Deployed via GitHub Actions
// with the SWA deploy token (see templates/platform/github/workflows). Staging
// runs on Free, prod on Standard (Standard adds SLA, custom auth, more envs).
//
// VITE_* values are baked at BUILD time by the workflow, not set here. App
// settings on the SWA are only for the (optional) linked backend / runtime.

@description('Static Web App name, e.g. swa-<app>-<stage>.')
param name string

@description('Azure region. SWA is available in a limited set: eastus2, centralus, westus2, eastasia, westeurope.')
param location string = 'eastus2'

@description('Resource tags.')
param tags object = {}

@description('SKU: Free for staging, Standard for prod.')
@allowed([
  'Free'
  'Standard'
])
param sku string = 'Free'

resource swa 'Microsoft.Web/staticSites@2023-12-01' = {
  name: name
  location: location
  tags: tags
  sku: {
    name: sku
    tier: sku
  }
  properties: {
    // Repo/branch are wired by the deploy workflow using the API token, so we
    // provision an "unlinked" site here and let CI push builds to it.
    allowConfigFileUpdates: true
    stagingEnvironmentPolicy: 'Enabled'
  }
}

output id string = swa.id
output name string = swa.name
output defaultHostname string = swa.properties.defaultHostname
