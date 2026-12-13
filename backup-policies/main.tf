resource "azurerm_recovery_services_vault" "backup" {
  name                         = "rsv-${var.environment_prefix}-backup-01"
  location                     = var.location
  resource_group_name          = var.resource_group_name
  sku                          = "Standard"
  storage_mode_type            = "GeoRedundant"
  cross_region_restore_enabled = true
  soft_delete_enabled          = true
  tags                         = var.tags
}

resource "azurerm_backup_policy_vm" "tier1_gfs" {
  name                           = "pol-${var.environment_prefix}-vm-tier1-gfs"
  resource_group_name            = var.resource_group_name
  recovery_vault_name            = azurerm_recovery_services_vault.backup.name
  policy_type                    = "V2"
  timezone                       = "UTC"
  instant_restore_retention_days = 5

  backup {
    frequency = "Daily"
    time      = "02:00"
  }

  retention_daily {
    count = 30
  }

  retention_weekly {
    count    = 12
    weekdays = ["Sunday"]
  }

  retention_monthly {
    count    = 12
    weekdays = ["Sunday"]
    weeks    = ["First"]
  }

  retention_yearly {
    count    = 5
    weekdays = ["Sunday"]
    weeks    = ["First"]
    months   = ["January"]
  }
}

resource "azurerm_backup_policy_file_share" "enterprise_files" {
  name                = "pol-${var.environment_prefix}-fileshare-daily"
  resource_group_name = var.resource_group_name
  recovery_vault_name = azurerm_recovery_services_vault.backup.name
  timezone            = "UTC"

  backup {
    frequency = "Daily"
    time      = "03:00"
  }

  retention_daily {
    count = 30
  }

  retention_weekly {
    count    = 12
    weekdays = ["Sunday"]
  }
}
