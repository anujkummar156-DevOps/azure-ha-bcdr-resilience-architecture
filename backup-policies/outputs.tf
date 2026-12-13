output "vault_id" {
  value = azurerm_recovery_services_vault.backup.id
}

output "vault_name" {
  value = azurerm_recovery_services_vault.backup.name
}

output "vm_policy_id" {
  value = azurerm_backup_policy_vm.tier1_gfs.id
}

output "file_share_policy_id" {
  value = azurerm_backup_policy_file_share.enterprise_files.id
}
