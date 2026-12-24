# Funciones compartidas por los scripts. No se ejecuta directamente.

# Object ID de quien inició sesión. Algunas universidades bloquean la consulta
# al directorio; en ese caso se lee del token de acceso, sin mostrarlo.
mi_object_id() {
  local id carga
  id=$(az ad signed-in-user show --query id -o tsv 2>/dev/null) || id=""
  if [ -z "$id" ]; then
    carga=$(az account get-access-token --query accessToken -o tsv | cut -d. -f2 | tr '_-' '/+')
    while [ $((${#carga} % 4)) -ne 0 ]; do carga="${carga}="; done
    id=$(printf '%s' "$carga" | openssl base64 -d -A | sed -n 's/.*"oid":"\([^"]*\)".*/\1/p')
  fi
  [ -n "$id" ] || { echo "No pude leer tu Object ID." >&2; return 1; }
  printf '%s\n' "$id"
}
