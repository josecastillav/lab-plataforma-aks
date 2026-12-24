variable "nombre" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "subnet_id" {
  type = string
}

variable "vm_size" {
  type = string
}

variable "node_count" {
  type = number
}

variable "version_plano_control" {
  type = string
}

variable "version_nodos" {
  type = string
}

variable "admin_object_id" {
  type      = string
  sensitive = true
}

variable "monitoreo_habilitado" {
  type = bool
}

variable "tags" {
  type = map(string)
}
