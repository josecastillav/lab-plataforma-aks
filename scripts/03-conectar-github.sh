#!/usr/bin/env bash
# Permite que GitHub Actions entre a Azure sin claves (OIDC).
# Crea una identidad administrada que solo confía en este repositorio:
#   - desde un pull request, para el plan
#   - desde la rama main, para el apply
# Necesita: az con sesión iniciada, gh con sesión iniciada y el script 01 ya ejecutado.
set -euo pipefail
cd "$(dirname "$0")/.."

RG_LAB="rg-lab-aks"
RG_ESTADO="rg-lab-estado"
IDENTIDAD="id-github-actions"

REPO=$(gh repo view --json nameWithOwner -q .nameWithOwner)
DUENO=${REPO%/*}
NOMBRE=${REPO#*/}
DUENO_ID=$(gh api "repos/$REPO" --jq .owner.id)
REPO_ID=$(gh api "repos/$REPO" --jq .id)
# Los repositorios creados desde el 15 de julio de 2026 incluyen los id numéricos.
SUJETO="repo:${DUENO}@${DUENO_ID}/${NOMBRE}@${REPO_ID}"

leer() { sed -n "s/^$2 *= *\"\(.*\)\"/\1/p" "terraform/$1"; }
CUENTA=$(leer backend.hcl storage_account_name)

echo "1/3 Creando la identidad y sus credenciales federadas..."
az identity create -n "$IDENTIDAD" -g "$RG_ESTADO" -o none
CLIENTE=$(az identity show -n "$IDENTIDAD" -g "$RG_ESTADO" --query clientId -o tsv)
PRINCIPAL=$(az identity show -n "$IDENTIDAD" -g "$RG_ESTADO" --query principalId -o tsv)
federar() {
  az identity federated-credential create --identity-name "$IDENTIDAD" -g "$RG_ESTADO" \
    --name "$1" --issuer https://token.actions.githubusercontent.com \
    --subject "$2" --audiences api://AzureADTokenExchange -o none
}
federar pull-request "${SUJETO}:pull_request"
federar rama-main "${SUJETO}:ref:refs/heads/main"

echo "2/3 Asignando permisos, limitados al grupo del laboratorio y al estado..."
RG_LAB_ID=$(az group show -n "$RG_LAB" --query id -o tsv)
CUENTA_ID=$(az storage account show -n "$CUENTA" -g "$RG_ESTADO" --query id -o tsv)
asignar() {
  az role assignment create --assignee-object-id "$PRINCIPAL" \
    --assignee-principal-type ServicePrincipal --role "$1" --scope "$2" -o none
}
asignar "Contributor" "$RG_LAB_ID"
# Terraform crea asignaciones de roles (AcrPull, Key Vault), y Contributor no puede.
asignar "Role Based Access Control Administrator" "$RG_LAB_ID"
asignar "Storage Blob Data Contributor" "$CUENTA_ID"

echo "3/3 Guardando la configuración en GitHub..."
# No son contraseñas. Van como secretos para que no salgan en los registros públicos.
gh secret set AZURE_CLIENT_ID --body "$CLIENTE"
gh secret set AZURE_TENANT_ID --body "$(az account show --query tenantId -o tsv)"
gh secret set AZURE_SUBSCRIPTION_ID --body "$(az account show --query id -o tsv)"
gh secret set ADMIN_OBJECT_ID --body "$(leer terraform.tfvars admin_object_id)"
gh secret set MI_IP --body "$(leer terraform.tfvars mi_ip)"
gh variable set SUFIJO --body "$(leer terraform.tfvars sufijo)"
gh variable set CUENTA_ESTADO --body "$CUENTA"

echo "Listo. Sujeto registrado en Azure: $SUJETO"
