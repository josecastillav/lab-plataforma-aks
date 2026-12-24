#!/usr/bin/env bash
# Copia los datos que creó Terraform a k8s/overlays/azure.
# Ninguno es secreto. Hay que repetirlo si destruyes y vuelves a crear,
# porque la identidad de la aplicación cambia.
set -euo pipefail
cd "$(dirname "$0")/.."

salida() { terraform -chdir=terraform output -raw "$1"; }

ACR=$(salida acr_login_server)
KV=$(salida key_vault_name)
CLIENTE=$(salida app_client_id)
TENANT=$(salida tenant_id)

cat > k8s/overlays/azure/valores.yaml <<EOF
# Generado por scripts/02-actualizar-overlay.sh
apiVersion: v1
kind: ConfigMap
metadata:
  name: valores
  annotations:
    config.kubernetes.io/local-config: "true" # solo lo usa Kustomize; no llega al clúster
data:
  imagen: "$ACR/podinfo"
  keyVault: "$KV"
  clientId: "$CLIENTE"
  tenantId: "$TENANT"
EOF

git --no-pager diff --stat -- k8s/overlays/azure || true
echo "Revisa el resultado con: kubectl kustomize k8s/overlays/azure"
