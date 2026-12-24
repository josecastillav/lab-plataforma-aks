# Laboratorio: plataforma AKS con Terraform y GitOps

Laboratorio personal. Crea una red y un clúster AKS con Terraform, despliega una
aplicación de ejemplo con Argo CD y practica diagnóstico de fallas.
No es un ambiente de producción.

## Qué hay aquí

| Carpeta | Contenido |
| --- | --- |
| `terraform/` | Red, AKS, registro de imágenes, Key Vault, identidades y monitoreo |
| `k8s/base` | La aplicación: despliegue, servicio, presupuesto de interrupción y políticas de red |
| `k8s/overlays` | Lo que cambia entre el clúster local y Azure |
| `gitops/` | Aplicaciones de Argo CD |
| `fallas/` | Ocho fallas para diagnosticar; las respuestas están en `SOLUCIONES.md` |
| `scripts/` | Preparación de Azure, conexión con GitHub y limpieza |
| `docs/` | Procedimiento de actualización y plantilla de análisis de causa raíz |
| `.github/workflows/` | Validación, plan en el pull request y apply manual |

## Decisiones

- **Sin claves guardadas.** GitHub entra a Azure con OIDC, el pod lee Key Vault con
  Workload ID y el clúster descarga imágenes con el rol AcrPull.
- **Sin cuentas locales en AKS.** Entra ID autentica y Azure RBAC autoriza.
- **Estado remoto** en Blob Storage, con bloqueo y versionado.
- **El apply se lanza a mano** desde `main`, después de revisar el plan en el pull request.

## Diferencias con producción

Un solo nodo, plano de control gratuito y sin SLA, API pública, registro y Key Vault sin
Private Endpoint, una sola identidad para plan y apply, y HTTP sin TLS. Son decisiones
de costo y tiempo del laboratorio.

## Probar sin gastar

```bash
terraform -chdir=terraform init -backend=false
terraform -chdir=terraform test

kind create cluster --config scripts/kind.yaml
kubectl apply -k k8s/overlays/local
```
