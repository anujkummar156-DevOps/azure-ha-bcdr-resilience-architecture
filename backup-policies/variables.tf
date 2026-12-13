variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "environment_prefix" {
  type = string
}

variable "tags" {
  type = map(string)
}
