variable "resource_group_name" {
  description = "Grupo de recursos del laboratorio. Lo crea el script 01."
  type        = string
  default     = "rg-lab-aks"
}

variable "sufijo" {
  description = "Texto corto para que los nombres globales (ACR, Key Vault) no choquen con los de otras personas."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{4,8}$", var.sufijo))
    error_message = "Usa de 4 a 8 letras minúsculas o números."
  }
}

variable "admin_object_id" {
  description = "Object ID de Entra ID de la persona que administra el clúster."
  type        = string
  sensitive   = true
}

variable "mi_ip" {
  description = "Tu IP pública. Es la única que puede abrir la aplicación por el puerto 80."
  type        = string
  sensitive   = true

  validation {
    condition     = can(cidrnetmask("${var.mi_ip}/32"))
    error_message = "Escribe una dirección IPv4 sin máscara, por ejemplo 203.0.113.10."
  }
}

variable "vm_size" {
  description = "Tamaño del nodo. El script 01 lo cambia si le das otro. AKS no admite la serie B en el node pool de sistema."
  type        = string
  default     = "Standard_D2s_v4"
}

variable "node_count" {
  description = "Cantidad de nodos."
  type        = number
  default     = 1
}

# Dos variables separadas para practicar la actualización en orden:
# primero el plano de control, después los nodos.
variable "version_plano_control" {
  description = "Versión menor de Kubernetes del plano de control."
  type        = string
  default     = "1.36"
}

variable "version_nodos" {
  description = "Versión menor de Kubernetes de los nodos. Nunca mayor que la del plano de control."
  type        = string
  default     = "1.36"

  validation {
    condition     = tonumber(split(".", var.version_nodos)[1]) <= tonumber(split(".", var.version_plano_control)[1])
    error_message = "Los nodos no pueden ir por delante del plano de control. Sube primero version_plano_control."
  }
}

variable "monitoreo_habilitado" {
  description = "Crea Log Analytics y activa Container insights. Se activa en el día 3."
  type        = bool
  default     = false
}
