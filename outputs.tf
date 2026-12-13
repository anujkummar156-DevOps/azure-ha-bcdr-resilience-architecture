output "primary_lb_public_ip" {
  description = "Zone-redundant Standard Load Balancer public IP in the primary region."
  value       = module.availability_zones.lb_public_ip_address
}

output "backup_vault_name" {
  description = "Recovery Services Vault name for GRS + Cross-Region Restore backups."
  value       = module.backup_policies.vault_name
}

output "asr_vault_name" {
  description = "Secondary region Recovery Services Vault name for Azure Site Recovery."
  value       = module.azure_site_recovery.asr_vault_name
}

output "sql_failover_group_fqdn" {
  description = "Read-write listener FQDN for the Azure SQL Auto-Failover Group."
  value       = module.geo_redundancy.sql_failover_group_fqdn
}

output "traffic_manager_fqdn" {
  description = "Global Traffic Manager DNS endpoint routing across primary and DR regions."
  value       = module.geo_redundancy.traffic_manager_fqdn
}

output "ragrs_storage_secondary_endpoint" {
  description = "Read-only secondary geo-redundant Blob endpoint (RA-GRS)."
  value       = module.geo_redundancy.storage_secondary_blob_endpoint
}
