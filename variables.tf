variable "primary_location" {
  description = "Primary Azure region supporting Availability Zones (e.g., eastus2)."
  type        = string
  default     = "eastus2"
}

variable "secondary_location" {
  description = "Paired DR Azure region for cross-region BCDR (e.g., centralus)."
  type        = string
  default     = "centralus"
}

variable "environment_prefix" {
  description = "Naming prefix for resilience infrastructure."
  type        = string
  default     = "ent"
}

variable "vmss_sku" {
  description = "VM SKU for the multi-AZ Virtual Machine Scale Set."
  type        = string
  default     = "Standard_D2s_v5"
}

variable "vmss_instances" {
  description = "Initial instance count spread across Availability Zones 1, 2, and 3."
  type        = number
  default     = 3
}

variable "vm_admin_username" {
  description = "Administrator username for VMSS compute instances."
  type        = string
  default     = "azureuser"
}

variable "vm_ssh_public_key" {
  description = "SSH public key for VMSS instances (provide via TF_VAR_vm_ssh_public_key)."
  type        = string
  default     = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIExamplePlaceholderKeyReplaceBeforeApply bcdr-ops@example.com"
}

variable "sql_admin_username" {
  description = "Azure SQL Server administrator login."
  type        = string
  default     = "sqladmin_bcdr"
}

variable "sql_admin_password" {
  description = "Azure SQL Server administrator password (supply via TF_VAR_sql_admin_password)."
  type        = string
  sensitive   = true
  default     = "CHANGE_ME_STRONG_SQL_PASS!"
}

variable "tags" {
  description = "Standard governance and BCDR tier tags."
  type        = map(string)
  default = {
    Architecture = "HA-BCDR"
    Criticality  = "Tier-1-MissionCritical"
    ManagedBy    = "Terraform"
  }
}
