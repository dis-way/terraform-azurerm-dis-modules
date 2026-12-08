locals {
  soc_monitoring_enabled = var.soc_data_collection_rule_id != null
}

# Azure Monitor Agent, authenticating with the VM's system-assigned identity.
resource "azurerm_virtual_machine_extension" "azure_monitor_agent" {
  count = local.soc_monitoring_enabled ? 1 : 0

  name                       = "AzureMonitorLinuxAgent"
  virtual_machine_id         = azurerm_linux_virtual_machine.main.id
  publisher                  = "Microsoft.Azure.Monitor"
  type                       = "AzureMonitorLinuxAgent"
  type_handler_version       = "1.0"
  auto_upgrade_minor_version = true
  automatic_upgrade_enabled  = true
  tags                       = local.tags
}

# Associates the VM with the security team's DCR, which decides what is collected
# and sends it to the SOC Sentinel workspace. The name matches what the tenant
# policy checks for, so the policy sees the VM as compliant and does not add a
# second association.
resource "azurerm_monitor_data_collection_rule_association" "soc" {
  count = local.soc_monitoring_enabled ? 1 : 0

  name                    = "linuxSocConfigurationAccessRule"
  target_resource_id      = azurerm_linux_virtual_machine.main.id
  data_collection_rule_id = var.soc_data_collection_rule_id
  description             = "SOC syslog collection for ${var.name}"

  depends_on = [azurerm_virtual_machine_extension.azure_monitor_agent]
}
