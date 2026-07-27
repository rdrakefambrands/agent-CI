// Key Vault — the standard secret store for every FamBrands app.
//
// Hardened defaults (the direction Heimdall's 2026-05 remediation moved toward,
// promoted here to the baseline so no app ships the legacy posture):
//   - RBAC authorization mode (NOT access policies). Grant workloads the
//     built-in "Key Vault Secrets User" role; grant humans "Secrets Officer".
//   - Soft delete + purge protection ON (purge protection is irreversible).
//
// Secret VALUES are never set in Bicep — they are sensitive and belong in CI /
// `az keyvault secret set`. This module only provisions the vault and (optionally)
// grants a workload identity read access. The standard secret-name contract lives
// in ../README.md and templates/platform/env/.env.example.

@description('Vault name (3-24 chars, alphanumeric + hyphens, globally unique), e.g. kv-<app>-<stage>.')
@minLength(3)
@maxLength(24)
param name string

@description('Azure region.')
param location string

@description('Resource tags.')
param tags object = {}

@description('Soft-delete retention window in days.')
@minValue(7)
@maxValue(90)
param softDeleteRetentionInDays int = 90

@description('Object ID of the workload identity to grant Secrets User. Empty = grant nothing here.')
param workloadPrincipalId string = ''

// Built-in role: Key Vault Secrets User (data-plane get/list on secrets).
var secretsUserRoleId = '4633458b-17de-408a-b874-0445c86b69e6'

resource vault 'Microsoft.KeyVault/vaults@2023-07-01' = {
  name: name
  location: location
  tags: tags
  properties: {
    sku: {
      family: 'A'
      name: 'standard'
    }
    tenantId: subscription().tenantId
    enableRbacAuthorization: true
    enableSoftDelete: true
    softDeleteRetentionInDays: softDeleteRetentionInDays
    enablePurgeProtection: true
    publicNetworkAccess: 'Enabled'
    networkAcls: {
      defaultAction: 'Allow'
      bypass: 'AzureServices'
    }
  }
}

resource secretsUser 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(workloadPrincipalId)) {
  name: guid(vault.id, workloadPrincipalId, secretsUserRoleId)
  scope: vault
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', secretsUserRoleId)
    principalId: workloadPrincipalId
    principalType: 'ServicePrincipal'
  }
}

output id string = vault.id
output name string = vault.name
output uri string = vault.properties.vaultUri
