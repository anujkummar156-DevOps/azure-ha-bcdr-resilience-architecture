resource "azurerm_resource_group" "primary" {
  name     = "rg-${var.environment_prefix}-bcdr-primary-01"
  location = var.primary_location
  tags     = merge(var.tags, { RegionRole = "Primary" })
}

resource "azurerm_resource_group" "secondary" {
  name     = "rg-${var.environment_prefix}-bcdr-dr-01"
  location = var.secondary_location
  tags     = merge(var.tags, { RegionRole = "Secondary-DR" })
}

module "availability_zones" {
  source              = "./availability-zones"
  resource_group_name = azurerm_resource_group.primary.name
  location            = azurerm_resource_group.primary.location
  environment_prefix  = var.environment_prefix
  vmss_sku            = var.vmss_sku
  vmss_instances      = var.vmss_instances
  vm_admin_username   = var.vm_admin_username
  vm_ssh_public_key   = var.vm_ssh_public_key
  tags                = var.tags
}

module "backup_policies" {
  source              = "./backup-policies"
  resource_group_name = azurerm_resource_group.primary.name
  location            = azurerm_resource_group.primary.location
  environment_prefix  = var.environment_prefix
  tags                = var.tags
}

module "azure_site_recovery" {
  source             = "./azure-site-recovery"
  primary_rg_name    = azurerm_resource_group.primary.name
  primary_location   = azurerm_resource_group.primary.location
  secondary_rg_name  = azurerm_resource_group.secondary.name
  secondary_location = azurerm_resource_group.secondary.location
  environment_prefix = var.environment_prefix
  primary_vnet_id    = module.availability_zones.primary_vnet_id
  tags               = var.tags
}

module "geo_redundancy" {
  source                  = "./geo-redundancy"
  primary_rg_name         = azurerm_resource_group.primary.name
  primary_location        = azurerm_resource_group.primary.location
  secondary_rg_name       = azurerm_resource_group.secondary.name
  secondary_location      = azurerm_resource_group.secondary.location
  environment_prefix      = var.environment_prefix
  primary_lb_public_ip_id = module.availability_zones.lb_public_ip_id
  sql_admin_username      = var.sql_admin_username
  sql_admin_password      = var.sql_admin_password
  tags                    = var.tags
}
