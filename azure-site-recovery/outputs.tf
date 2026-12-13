output "asr_vault_id" {
  value = azurerm_recovery_services_vault.asr.id
}

output "asr_vault_name" {
  value = azurerm_recovery_services_vault.asr.name
}

output "dr_target_vnet_id" {
  value = azurerm_virtual_network.dr_target.id
}

output "dr_test_bubble_vnet_id" {
  value = azurerm_virtual_network.dr_test_bubble.id
}

output "replication_policy_id" {
  value = azurerm_site_recovery_replication_policy.tier1.id
}
