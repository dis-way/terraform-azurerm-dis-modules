locals {
  resource_group_name = provider::azurerm::parse_resource_id(var.resource_group_id)["resource_group_name"]
}

resource "azurerm_data_protection_backup_vault" "this" {
  name                = var.name
  resource_group_name = local.resource_group_name
  location            = var.location
  datastore_type      = "VaultStore"
  tags                = var.tags

  # Geo-redundant storage keeps a second copy in the paired region.
  # Azure cannot change the redundancy after the vault protects a server.
  redundancy                   = "GeoRedundant"
  cross_region_restore_enabled = false

  soft_delete                = "On"
  retention_duration_in_days = 14
  immutability               = "Disabled"

  identity {
    type = "SystemAssigned"
  }

  lifecycle {
    # The vault holds the copies of all servers. Terraform does not own the backup instances.
    prevent_destroy = true
  }
}

resource "azurerm_data_protection_backup_policy_postgresql_flexible_server" "this" {
  name     = "pgsql-weekly-${lower(var.retention_duration)}"
  vault_id = azurerm_data_protection_backup_vault.this.id

  backup_repeating_time_intervals = ["R/${var.backup_start_time}/P1W"]
  time_zone                       = "UTC"

  default_retention_rule {
    life_cycle {
      duration        = var.retention_duration
      data_store_type = "VaultStore"
    }
  }
}

# The backup service uses the vault identity to read the servers and to start their backups.
resource "azurerm_role_assignment" "reader" {
  scope                = var.resource_group_id
  role_definition_name = "Reader"
  principal_id         = azurerm_data_protection_backup_vault.this.identity[0].principal_id
}

resource "azurerm_role_assignment" "long_term_retention_backup" {
  scope                = var.resource_group_id
  role_definition_name = "PostgreSQL Flexible Server Long Term Retention Backup Role"
  principal_id         = azurerm_data_protection_backup_vault.this.identity[0].principal_id
}
