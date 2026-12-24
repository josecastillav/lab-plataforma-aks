#!/usr/bin/env bash
# Limpieza final, después de la entrevista. Borra también el estado de Terraform
# y la identidad de GitHub. Para cerrar un día normal usa "terraform destroy".
set -euo pipefail
echo "Se borrarán rg-lab-aks y rg-lab-estado en: $(az account show --query name -o tsv)"
read -r -p "Escribe borrar para confirmar: " r
[ "$r" = "borrar" ] || { echo "Cancelado."; exit 1; }
az group delete -n rg-lab-aks --yes
az group delete -n rg-lab-estado --yes
az group list --query "[?starts_with(name,'rg-lab') || starts_with(name,'MC_rg-lab')].name" -o tsv
echo "Si no aparece ningún grupo encima de esta línea, no queda nada del laboratorio."
