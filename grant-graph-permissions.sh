#!/bin/bash
# ============================================================
# grant-graph-permissions.sh
# Grants Microsoft Graph API app role assignments to an Azure
# App Service managed identity via the Azure CLI.
#
# Usage:
#   export WEBAPP_NAME=app-my-portal
#   export RESOURCE_GROUP=rg-my-project
#   ./grant-graph-permissions.sh
#
# NOTE: Illustrative sample. Production version is called as a
#       post-deployment step in the CI/CD pipeline (after Bicep
#       deploys the App Service) and includes idempotency checks
#       to skip roles already assigned. Requires az login with a
#       principal that has Application Administrator or Global Admin.
# ============================================================

set -euo pipefail

WEBAPP_NAME="${WEBAPP_NAME:-<your-app-service-name>}"
RESOURCE_GROUP="${RESOURCE_GROUP:-<your-resource-group>}"

echo "Resolving managed identity for '${WEBAPP_NAME}'..."
PRINCIPAL_ID="$(az webapp identity show \
  --name "${WEBAPP_NAME}" \
  --resource-group "${RESOURCE_GROUP}" \
  --query principalId \
  --output tsv)"

if [[ -z "${PRINCIPAL_ID}" ]]; then
  echo "ERROR: Managed identity not found. Enable a system-assigned identity first:" >&2
  echo "  az webapp identity assign --name ${WEBAPP_NAME} --resource-group ${RESOURCE_GROUP}" >&2
  exit 1
fi

echo "Principal ID: ${PRINCIPAL_ID}"

# Microsoft Graph service principal (well-known, same in every tenant)
GRAPH_APP_ID="00000003-0000-0000-c000-000000000000"
echo "Fetching Microsoft Graph service principal..."
RESOURCE_ID="$(az ad sp show --id "${GRAPH_APP_ID}" --query id --output tsv)"

if [[ -z "${RESOURCE_ID}" ]]; then
  echo "ERROR: Microsoft Graph service principal not found in tenant." >&2
  exit 1
fi

# ── App Role IDs (stable across all tenants) ──────────────────────────────────
# Format: [APP_ROLE_ID]="Friendly name"
declare -A APP_ROLE_MAP=(
  ["df021288-bdef-4463-88db-98f22de89214"]="User.Read.All"
  ["5b567255-7703-4780-807c-7be8301ae99b"]="Group.Read.All"
  ["dc377aa6-52d8-4e23-b271-2a7ae04cedf3"]="DeviceManagementConfiguration.Read.All"
  ["7a6ee1e7-141e-4cec-ae74-d9db155731ff"]="DeviceManagementApps.Read.All"
  ["246dd0d5-5bd0-4def-940b-0421030a5b68"]="Policy.Read.All"
  ["7ab1d382-f21e-4acd-a863-ba3e13f7da61"]="Directory.Read.All"
)

echo ""
echo "Granting Graph API permissions to managed identity..."
for APP_ROLE_ID in "${!APP_ROLE_MAP[@]}"; do
  PERMISSION_NAME="${APP_ROLE_MAP[${APP_ROLE_ID}]}"
  echo "  → ${PERMISSION_NAME} (${APP_ROLE_ID})"

  az rest \
    --method POST \
    --uri "https://graph.microsoft.com/v1.0/servicePrincipals/${PRINCIPAL_ID}/appRoleAssignments" \
    --headers "Content-Type=application/json" \
    --body "{
      \"principalId\": \"${PRINCIPAL_ID}\",
      \"resourceId\":  \"${RESOURCE_ID}\",
      \"appRoleId\":   \"${APP_ROLE_ID}\"
    }" > /dev/null
done

echo ""
echo "All Graph API permissions granted successfully."
echo "Managed identity '${WEBAPP_NAME}' can now call Microsoft Graph."
