#!/usr/bin/env bash
# Crea lo mínimo que Terraform necesita antes de empezar:
#   - un grupo de recursos vacío para el laboratorio
#   - una cuenta de almacenamiento para guardar el estado
# También escribe terraform/terraform.tfvars y terraform/backend.hcl.
# Se puede ejecutar más de una vez.
#
# Uso: ./scripts/01-preparar-azure.sh [region] [tamaño-de-nodo]
# Sin argumentos usa mexicocentral y Standard_D2s_v4.
set -euo pipefail
cd "$(dirname "$0")/.."
. scripts/comun.sh

REGION="${1:-mexicocentral}"
TAMANO="${2:-Standard_D2s_v4}"
RG_LAB="rg-lab-aks"
RG_ESTADO="rg-lab-estado"

SUB_ID=$(az account show --query id -o tsv)
MI_ID=$(mi_object_id)
MI_IP=$(curl -fsS4 https://api.ipify.org)

# Sufijo estable: sale del id de la suscripción, así no cambia entre ejecuciones.
SUFIJO=$(printf '%s' "$SUB_ID" | shasum -a 256 | cut -c1-6)
CUENTA="stlabestado${SUFIJO}"

echo "Suscripción: $(az account show --query name -o tsv)"
echo "Región:      $REGION"
echo "Sufijo:      $SUFIJO"

echo "1/4 Registrando resource providers (la primera vez tarda unos minutos)..."
for rp in Microsoft.ContainerService Microsoft.ContainerRegistry Microsoft.KeyVault \
  Microsoft.Network Microsoft.Compute Microsoft.Storage Microsoft.ManagedIdentity \
  Microsoft.OperationalInsights Microsoft.OperationsManagement Microsoft.Insights; do
  az provider register --namespace "$rp" --wait
done

# Si a la región le falta algo, se detiene aquí, antes de crear nada.
./scripts/00-comprobar-region.sh "$REGION" "$TAMANO"

echo "2/4 Creando grupos de recursos..."
az group create -n "$RG_ESTADO" -l "$REGION" -o none
az group create -n "$RG_LAB" -l "$REGION" -o none

echo "3/4 Creando el almacenamiento del estado..."
az storage account create -n "$CUENTA" -g "$RG_ESTADO" -l "$REGION" \
  --sku Standard_LRS --min-tls-version TLS1_2 \
  --allow-blob-public-access false --allow-shared-key-access false -o none
# Versionado: permite recuperar un estado anterior.
az storage account blob-service-properties update --account-name "$CUENTA" \
  -g "$RG_ESTADO" --enable-versioning true -o none
CUENTA_ID=$(az storage account show -n "$CUENTA" -g "$RG_ESTADO" --query id -o tsv)
az role assignment create --assignee-object-id "$MI_ID" --assignee-principal-type User \
  --role "Storage Blob Data Contributor" --scope "$CUENTA_ID" -o none
# container-rm usa el plano de administración: no espera a que se propague el rol.
az storage container-rm create --storage-account "$CUENTA" -g "$RG_ESTADO" -n tfstate -o none

echo "4/4 Escribiendo terraform/backend.hcl y terraform/terraform.tfvars..."
cat > terraform/backend.hcl <<EOF
resource_group_name  = "$RG_ESTADO"
storage_account_name = "$CUENTA"
container_name       = "tfstate"
key                  = "lab-aks.tfstate"
use_azuread_auth     = true
EOF
if [ -f terraform/terraform.tfvars ]; then
  echo "   terraform.tfvars ya existe: no lo toco."
else
  cat > terraform/terraform.tfvars <<EOF
sufijo          = "$SUFIJO"
admin_object_id = "$MI_ID"
mi_ip           = "$MI_IP"
EOF
fi

# Va en variables.tf, y no en terraform.tfvars, para que el pipeline también lo use.
sed "s/\(default  *= \)\"Standard_[A-Za-z0-9_]*\"/\1\"$TAMANO\"/" terraform/variables.tf >terraform/variables.tf.nuevo
mv terraform/variables.tf.nuevo terraform/variables.tf
echo "   Tamaño de nodo: $TAMANO (en terraform/variables.tf)"

echo
echo "Listo. Antes de usar Terraform ejecuta:"
echo "  export ARM_SUBSCRIPTION_ID=$SUB_ID"
