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

variable "primary_lb_public_ip_id" {
  type = string
}

variable "sql_admin_username" {
  type = string
}

variable "sql_admin_password" {
  type      = string
  sensitive = true
}

variable "tags" {
  type = map(string)
}
