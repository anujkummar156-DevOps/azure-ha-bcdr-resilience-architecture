resource "azurerm_virtual_network" "dr_target" {
  name                = "vnet-${var.environment_prefix}-dr-target-01"
  location            = var.secondary_location
  resource_group_name = var.secondary_rg_name
  address_space       = ["10.50.0.0/16"]
  tags                = merge(var.tags, { Purpose = "ASR-Production-Failover" })
}

resource "azurerm_subnet" "dr_app" {
  name                 = "snet-${var.environment_prefix}-dr-app-01"
  resource_group_name  = var.secondary_rg_name
  virtual_network_name = azurerm_virtual_network.dr_target.name
  address_prefixes     = ["10.50.1.0/24"]
}

resource "azurerm_virtual_network" "dr_test_bubble" {
  name                = "vnet-${var.environment_prefix}-dr-test-bubble-01"
  location            = var.secondary_location
  resource_group_name = var.secondary_rg_name
  address_space       = ["10.99.0.0/16"]
  tags                = merge(var.tags, { Purpose = "ASR-Isolated-TestFailover" })
}

resource "azurerm_subnet" "dr_test_app" {
  name                 = "snet-${var.environment_prefix}-dr-test-app-01"
  resource_group_name  = var.secondary_rg_name
  virtual_network_name = azurerm_virtual_network.dr_test_bubble.name
  address_prefixes     = ["10.99.1.0/24"]
}

resource "azurerm_recovery_services_vault" "asr" {
  name                = "rsv-${var.environment_prefix}-asr-dr-01"
  location            = var.secondary_location
  resource_group_name = var.secondary_rg_name
  sku                 = "Standard"
  soft_delete_enabled = true
  tags                = var.tags
}

resource "azurerm_site_recovery_fabric" "primary" {
  name                = "fabric-${var.environment_prefix}-primary"
  resource_group_name = var.secondary_rg_name
  recovery_vault_name = azurerm_recovery_services_vault.asr.name
  location            = var.primary_location
}

resource "azurerm_site_recovery_fabric" "secondary" {
  name                = "fabric-${var.environment_prefix}-secondary"
  resource_group_name = var.secondary_rg_name
  recovery_vault_name = azurerm_recovery_services_vault.asr.name
  location            = var.secondary_location
}

resource "azurerm_site_recovery_protection_container" "primary" {
  name                 = "pc-${var.environment_prefix}-primary"
  resource_group_name  = var.secondary_rg_name
  recovery_vault_name  = azurerm_recovery_services_vault.asr.name
  recovery_fabric_name = azurerm_site_recovery_fabric.primary.name
}

resource "azurerm_site_recovery_protection_container" "secondary" {
  name                 = "pc-${var.environment_prefix}-secondary"
  resource_group_name  = var.secondary_rg_name
  recovery_vault_name  = azurerm_recovery_services_vault.asr.name
  recovery_fabric_name = azurerm_site_recovery_fabric.secondary.name
}

resource "azurerm_site_recovery_replication_policy" "tier1" {
  name                                                 = "asrpol-${var.environment_prefix}-tier1-rpo15m"
  resource_group_name                                  = var.secondary_rg_name
  recovery_vault_name                                  = azurerm_recovery_services_vault.asr.name
  recovery_point_retention_in_minutes                  = 1440 # 24 hours
  application_consistent_snapshot_frequency_in_minutes = 240  # 4 hours
}

resource "azurerm_site_recovery_protection_container_mapping" "primary_to_secondary" {
  name                                      = "pcm-${var.environment_prefix}-primary-to-dr"
  resource_group_name                       = var.secondary_rg_name
  recovery_vault_name                       = azurerm_recovery_services_vault.asr.name
  recovery_fabric_name                      = azurerm_site_recovery_fabric.primary.name
  recovery_source_protection_container_name = azurerm_site_recovery_protection_container.primary.name
  recovery_target_protection_container_id   = azurerm_site_recovery_protection_container.secondary.id
  recovery_replication_policy_id            = azurerm_site_recovery_replication_policy.tier1.id
}

resource "azurerm_site_recovery_network_mapping" "primary_to_dr" {
  name                        = "nm-${var.environment_prefix}-primary-to-dr"
  resource_group_name         = var.secondary_rg_name
  recovery_vault_name         = azurerm_recovery_services_vault.asr.name
  source_recovery_fabric_name = azurerm_site_recovery_fabric.primary.name
  target_recovery_fabric_name = azurerm_site_recovery_fabric.secondary.name
  source_network_id           = var.primary_vnet_id
  target_network_id           = azurerm_virtual_network.dr_target.id
}
