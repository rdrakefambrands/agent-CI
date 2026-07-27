# Platform Infrastructure (Bicep)

A hardened app-backend baseline as declarative Bicep — a replacement for
per-app imperative `az` provisioning scripts.

> **Manual template — `init` does not touch this directory.** Copy it into a
> target repo and parameterize by hand: fill the `{{...}}` placeholders in
> `params/*.bicepparam`, then follow the deploy order below. (An earlier draft
> claimed init substitutes and deploys this; it never did.)

## What it provisions

Per **app** (once, via `shared.bicep`):

| Resource | Purpose |
|---|---|
| Azure Container Registry (Basic, **admin disabled**) | API images for all stages; pulled via managed identity |

Per **stage** (`staging` + `prod`, via `main.bicep`):

| Resource | Name pattern | Notes |
|---|---|---|
| Log Analytics workspace | `law-<app>-<stage>` | Isolated per stage |
| Application Insights | `appi-<app>-<stage>` | Workspace-based |
| Key Vault | `kv-<app>-<stage>-<hash>` | **RBAC mode**, soft-delete + purge protection |
| User-assigned identity | `id-<app>-<stage>` | Shared runtime identity; `AcrPull` + `Key Vault Secrets User` |
| Container Apps environment | `cae-<app>-<stage>` | Bound to the stage's Log Analytics |
| Container App (API) | `ca-<app>-api-<stage>` | KV-backed secrets, App Insights wired, autoscale |
| Static Web App (web) | `swa-<app>-<stage>` | Free (staging) / Standard (prod) |

## Hardening choices

These bake a hardened default posture in, so no new app ships the legacy
patterns (company-specific remediation history lives in the origin repo's
internal notes, not in this kit):

- **Key Vault RBAC mode**, not access policies. Workloads get the built-in
  `Key Vault Secrets User` role; secret values resolve via managed identity.
- **ACR admin user disabled** — image pulls use the app identity + `AcrPull`.
- **Purge protection + soft delete** on every vault.
- **No secret literals in IaC** — values are set post-deploy (CI / `az keyvault
  secret set`). Bicep only creates the vault and grants read access.

## The standard secret contract (AuthN)

Every app's Key Vault carries at least these (RBAC/role secrets deliberately
**deferred** for now):

| Env var | KV secret name |
|---|---|
| `SUPABASE_URL` | `supabase-url` |
| `SUPABASE_SERVICE_ROLE_KEY` | `supabase-service-role-key` |
| `JWT_SECRET` | `jwt-secret` |
| `AZURE_AD_CLIENT_SECRET` | `AZURE-AD-CLIENT-SECRET` |

App-specific secrets (API keys, etc.) are appended via `appSecretMappings` in
the param file. Inside the Container App they surface as `secretRef` env vars;
inside an App Service they'd use `@Microsoft.KeyVault(SecretUri=...)` references.

## Staging model

Shared database project across stages, discriminated by a `production` data
flag (the `STAGING_MODE` env var is injected here: `true` for staging, `false`
for prod). Compute/secrets are fully separate per stage. Your API layer must
read `STAGING_MODE` and scope every user-facing query accordingly — that code
is app-specific and not part of this template.

## Deploy order

```bash
# 0. Resource group (one per stage, or one shared — your call)
az group create -n rg-<app> -l eastus

# 1. Shared resources (ACR) — once per app
az deployment group create -g rg-<app> -f shared.bicep -p appName=<app>
#    → note the acrName / acrLoginServer outputs

# 2. Each stage (fill acrName/acrLoginServer into the param files first)
az deployment group create -g rg-<app> -f main.bicep -p params/staging.bicepparam
az deployment group create -g rg-<app> -f main.bicep -p params/prod.bicepparam

# 3. Seed secret values (once)
az keyvault secret set --vault-name <kv> --name supabase-url --value "..."
#    ...repeat for the contract + app secrets

# 4. CI pushes the real API image + SWA build (wire your repo's own deploy workflows)
```

Preview any change without applying: append `--what-if` to a deployment command.

## Validate locally

```bash
az bicep build --file main.bicep     # compiles clean (no warnings/errors)
az bicep build --file shared.bicep
```
