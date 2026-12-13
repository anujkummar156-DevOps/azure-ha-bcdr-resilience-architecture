resource "random_string" "geo_suffix" {
  length  = 5
  special = false
  upper   = false
}

resource "azurerm_storage_account" "ragrs_data" {
  name                            = "st${var.environment_prefix}ragrs${random_string.geo_suffix.result}"
  resource_group_name             = var.primary_rg_name
  location                        = var.primary_location
  account_tier                    = "Standard"
  account_replication_type        = "RAGRS"
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  tags                            = var.tags

  blob_properties {
    versioning_enabled = true

    delete_retention_policy {
      days = 30
    }

    container_delete_retention_policy {
      days = 30
    }
  }
}

resource "azurerm_mssql_server" "primary" {
  name                         = "sql-${var.environment_prefix}-pri-${random_string.geo_suffix.result}"
  resource_group_name          = var.primary_rg_name
  location                     = var.primary_location
  version                      = "12.0"
  administrator_login          = var.sql_admin_username
  administrator_login_password = var.sql_admin_password
  minimum_tls_version          = "1.2"
  tags                         = merge(var.tags, { RegionRole = "Primary" })
}

resource "azurerm_mssql_server" "secondary" {
  name                         = "sql-${var.environment_prefix}-sec-${random_string.geo_suffix.result}"
  resource_group_name          = var.secondary_rg_name
  location                     = var.secondary_location
  version                      = "12.0"
  administrator_login          = var.sql_admin_username
  administrator_login_password = var.sql_admin_password
  minimum_tls_version          = "1.2"
  tags                         = merge(var.tags, { RegionRole = "Secondary-DR" })
}

resource "azurerm_mssql_database" "core_db" {
  name        = "db-${var.environment_prefix}-mission-critical"
  server_id   = azurerm_mssql_server.primary.id
  sku_name    = "S2"
  max_size_gb = 50
  tags        = var.tags
}

resource "azurerm_mssql_failover_group" "core_fg" {
  name      = "fog-${var.environment_prefix}-core-${random_string.geo_suffix.result}"
  server_id = azurerm_mssql_server.primary.id
  databases = [azurerm_mssql_database.core_db.id]

  partner_server {
    id = azurerm_mssql_server.secondary.id
  }

  read_write_endpoint_failover_policy {
    mode          = "Automatic"
    grace_minutes = 60
  }

  tags = var.tags
}

resource "azurerm_public_ip" "dr_standby" {
  name                = "pip-${var.environment_prefix}-dr-standby-01"
  location            = var.secondary_location
  resource_group_name = var.secondary_rg_name
  allocation_method   = "Static"
  sku                 = "Standard"
  domain_name_label   = "${var.environment_prefix}-bcdr-dr-standby-${random_string.geo_suffix.result}"
  tags                = merge(var.tags, { RegionRole = "Secondary-DR" })
}

resource "azurerm_traffic_manager_profile" "global_dr" {
  name                   = "tm-${var.environment_prefix}-bcdr-${random_string.geo_suffix.result}"
  resource_group_name    = var.primary_rg_name
  traffic_routing_method = "Priority"
  tags                   = var.tags

  dns_config {
    relative_name = "${var.environment_prefix}-bcdr-global-${random_string.geo_suffix.result}"
    ttl           = 30
  }

  monitor_config {
    protocol                     = "HTTP"
    port                         = 80
    path                         = "/healthz"
    interval_in_seconds          = 10
    timeout_in_seconds           = 5
    tolerated_number_of_failures = 3
  }
}

resource "azurerm_traffic_manager_azure_endpoint" "primary" {
  name               = "ep-primary-region"
  profile_id         = azurerm_traffic_manager_profile.global_dr.id
  priority           = 1
  weight             = 100
  target_resource_id = var.primary_lb_public_ip_id
}

resource "azurerm_traffic_manager_azure_endpoint" "secondary" {
  name               = "ep-secondary-dr-region"
  profile_id         = azurerm_traffic_manager_profile.global_dr.id
  priority           = 2
  weight             = 100
  target_resource_id = azurerm_public_ip.dr_standby.id
}
