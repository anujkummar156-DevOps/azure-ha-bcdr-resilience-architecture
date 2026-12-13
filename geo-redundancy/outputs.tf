output "storage_secondary_blob_endpoint" {
  value = azurerm_storage_account.ragrs_data.secondary_blob_endpoint
}

output "sql_failover_group_fqdn" {
  value = "${azurerm_mssql_failover_group.core_fg.name}.database.windows.net"
}

output "traffic_manager_fqdn" {
  value = azurerm_traffic_manager_profile.global_dr.fqdn
}
