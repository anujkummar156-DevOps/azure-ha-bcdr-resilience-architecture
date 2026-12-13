variable "primary_rg_name" {
  type = string
}

variable "primary_location" {
  type = string
}

variable "secondary_rg_name" {
  type = string
}

variable "secondary_location" {
  type = string
}

variable "environment_prefix" {
  type = string
}

variable "primary_vnet_id" {
  type = string
}

variable "tags" {
  type = map(string)
}
