#!/usr/bin/env bash
# Comprueba que una región tiene todo lo que usa el laboratorio.
# Solo lee: no crea nada ni gasta crédito.
#
# Uso: ./scripts/00-comprobar-region.sh [region] [tamaño-de-nodo]
set -euo pipefail

REGION="${1:-mexicocentral}"
TAMANO="${2:-Standard_D2s_v4}"
FALTA=0
bien() { echo "  bien   $1"; }
mal() { echo "  FALTA  $1"; FALTA=1; }

echo "Comprobando $REGION con $TAMANO..."

VERSIONES=$(az aks get-versions -l "$REGION" --query "values[].version" -o tsv | sort | tr '\n' ' ') || VERSIONES=""
for v in 1.36 1.37; do
  case " $VERSIONES " in
    *" $v "*) bien "AKS $v" ;;
    *) mal "AKS $v (la región ofrece: ${VERSIONES:-no se pudo leer})" ;;
  esac
done

# Los tamaños con restricciones para tu suscripción no cuentan como disponibles.
TAMANOS=$(az vm list-skus -l "$REGION" --size "$TAMANO" --resource-type virtualMachines \
  --query "[?!(restrictions[?type=='Location'])].name" -o tsv) || TAMANOS=""
if printf '%s\n' "$TAMANOS" | grep -qx "$TAMANO"; then
  bien "Tamaño $TAMANO"
else
  mal "Tamaño $TAMANO"
fi

while read -r proveedor tipo nombre; do
  # Azure devuelve "Mexico Central"; se compara sin espacios ni mayúsculas.
  UBICACIONES=$(az provider show -n "$proveedor" \
    --query "resourceTypes[?resourceType=='$tipo'].locations[]" -o tsv </dev/null | tr -d ' ' | tr '[:upper:]' '[:lower:]') || UBICACIONES=""
  if printf '%s\n' "$UBICACIONES" | grep -qx "$REGION"; then
    bien "$nombre"
  else
    mal "$nombre"
  fi
done <<'LISTA'
Microsoft.ContainerRegistry registries Container Registry
Microsoft.KeyVault vaults Key Vault
Microsoft.Storage storageAccounts Almacenamiento del estado
Microsoft.ManagedIdentity userAssignedIdentities Identidades administradas
Microsoft.Network virtualNetworks Red virtual
Microsoft.OperationalInsights workspaces Log Analytics
Microsoft.Insights dataCollectionRules Reglas de recolección
LISTA

if [ "$FALTA" -ne 0 ]; then
  echo "No uses $REGION sin revisar lo que falta. Prueba chilecentral o brazilsouth."
  exit 1
fi
echo "La región tiene todo lo que usa el laboratorio."
