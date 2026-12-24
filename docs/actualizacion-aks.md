# Procedimiento: actualizar la versión de Kubernetes en AKS

Completa los espacios con lo que observes en el laboratorio.

## Antes

- [ ] Versiones disponibles: `az aks get-upgrades -g rg-lab-aks -n lab-aks -o table`
- [ ] Notas de la versión revisadas y sin API retiradas en uso
- [ ] Cuota de vCPU para el nodo extra: `az vm list-usage -l mexicocentral -o table`
- [ ] Ningún PodDisruptionBudget en cero: `kubectl get pdb -A` (columna ALLOWED DISRUPTIONS)
- [ ] Ventana y responsable acordados
- [ ] Punto de no continuar definido: ________

## Durante

1. Pull request con `version_plano_control`. Revisar que el plan diga `update in-place`
   y nunca `must be replaced`.
2. Aplicar. Comprobar con `kubectl version`.
3. Pull request con `version_nodos`. Aplicar.
4. Observar: `kubectl get nodes -w` y `kubectl -n tienda get pods -o wide -w`.

## Después

- [ ] Nodos en `Ready` y en la versión nueva
- [ ] Pods de `kube-system` sanos
- [ ] La aplicación responde y Argo CD aparece `Synced` y `Healthy`
- [ ] Duración del plano de control: ____ min. Duración de los nodos: ____ min

## Si sale mal

El plano de control no vuelve a una versión menor anterior. Las salidas son detener los
nodos que faltan, corregir la carga que falla o pasar el tráfico a otro clúster.
