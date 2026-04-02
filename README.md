# Bash + Azure CLI — Grant Graph API Permissions

A shell script that grants Microsoft Graph application role assignments to an Azure App Service managed identity using the Azure CLI and Graph REST API.

## What it shows
- Resolving a web app's system-assigned managed identity principal ID via `az webapp identity show`
- Looking up the Microsoft Graph service principal by its well-known app ID
- Granting specific app role assignments (`User.Read.All`, `Group.Read.All`, `DeviceManagementConfiguration.Read.All`, etc.) via `az rest`
- Safe defaults via env vars — no hardcoded names or IDs
- `set -euo pipefail` for production-safe scripting

## Usage
```bash
export WEBAPP_NAME=app-my-portal
export RESOURCE_GROUP=rg-my-project
./grant-graph-permissions.sh
```

## Part of a larger solution
This script is called as a post-deployment step in the CI/CD pipeline, immediately after the Bicep module creates the App Service. In production it also performs idempotency checks to skip roles already assigned.

## Stack
`Bash` · `Azure CLI` · `Microsoft Graph API` · `Entra ID` · `Managed Identity`
