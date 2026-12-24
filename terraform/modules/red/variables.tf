variable "nombre" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "mi_ip" {
  type      = string
  sensitive = true
}

variable "tags" {
  type = map(string)
}
