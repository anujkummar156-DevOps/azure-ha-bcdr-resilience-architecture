variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "environment_prefix" {
  type = string
}

variable "vmss_sku" {
  type = string
}

variable "vmss_instances" {
  type = number
}

variable "vm_admin_username" {
  type = string
}

variable "vm_ssh_public_key" {
  type = string
}

variable "tags" {
  type = map(string)
}
