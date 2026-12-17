output "vault_id" {
  description = "This is the resource ID of the Data Protection backup vault."
  value       = azurerm_data_protection_backup_vault.this.id
}

output "backup_policy_id" {
  description = "This is the resource ID of the weekly backup policy. The dis-pgsql operator sets it on each backup instance."
  value       = azurerm_data_protection_backup_policy_postgresql_flexible_server.this.id
}
