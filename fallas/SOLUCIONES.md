# Soluciones de las ocho fallas

Ábrelo solo después de escribir tu propio diagnóstico.

| Falla | Causa | Dónde se ve |
| --- | --- | --- |
| 01 catálogo | La etiqueta `7.1.0-estable` no existe | `kubectl describe pod`: `Failed to pull image` |
| 02 pagos | Falta la variable `DB_HOST` | `kubectl logs --previous` |
| 03 reportes | El límite de 32Mi no alcanza | `describe`: `OOMKilled`, código 137 |
| 04 motor | Pide 200 CPU y ningún nodo las tiene | Eventos: `Insufficient cpu` |
| 05 carrito | El Service busca `app: carritos`, con «s» | `kubectl get endpointslices`: sin direcciones |
| 06 base | La StorageClass `ssd-rapido` no existe | `kubectl describe pvc datos` |
| 07 inventario | La ServiceAccount no tiene permiso para listar pods | Logs: `403 Forbidden`; `kubectl auth can-i` |
| 08 notificaciones | La política de salida no permite DNS | `nslookup` agota el tiempo; `describe networkpolicy` |

## Cómo se corrige cada una

En el trabajo, estos cambios van a Git. Aquí se hacen con `kubectl` para practicar rápido.

```bash
# 01
kubectl -n fallas set image deploy/catalogo app=docker.io/stefanprodan/podinfo:7.1.0

# 02
kubectl -n fallas set env deploy/pagos DB_HOST=base

# 03: antes de subir el límite, pregúntate si es una fuga de memoria o un consumo legítimo
kubectl -n fallas set resources deploy/reportes --limits=memory=128Mi --requests=memory=64Mi

# 04
kubectl -n fallas set resources deploy/motor --requests=cpu=100m

# 05
kubectl -n fallas patch service carrito -p '{"spec":{"selector":{"app":"carrito"}}}'

# 06: storageClassName no se puede cambiar, así que se vuelve a crear el PVC (está vacío)
kubectl get storageclass
kubectl -n fallas scale deploy/base --replicas=0
kubectl -n fallas delete pvc datos
sed 's/ssd-rapido/standard/' fallas/06.yaml | kubectl apply -f -

# 07: permiso mínimo, solo leer pods y solo en este namespace
kubectl -n fallas create role leer-pods --verb=get,list --resource=pods
kubectl -n fallas create rolebinding inventario-lee-pods --role=leer-pods --serviceaccount=fallas:inventario
kubectl auth can-i list pods -n fallas --as=system:serviceaccount:fallas:inventario

# 08
kubectl -n fallas patch networkpolicy salida-notificaciones --type=json -p '[
  {"op":"add","path":"/spec/egress/-","value":{
    "to":[{"namespaceSelector":{"matchLabels":{"kubernetes.io/metadata.name":"kube-system"}}}],
    "ports":[{"protocol":"UDP","port":53},{"protocol":"TCP","port":53}]}}]'
```
