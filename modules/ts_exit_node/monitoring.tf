resource "azurerm_virtual_machine_extension" "ama" {
  count = length(var.data_collection_rule_ids) > 0 ? 1 : 0

  name                       = "AzureMonitorLinuxAgent"
  virtual_machine_id         = azurerm_linux_virtual_machine.main.id
  publisher                  = "Microsoft.Azure.Monitor"
  type                       = "AzureMonitorLinuxAgent"
  type_handler_version       = "1.0"
  auto_upgrade_minor_version = true
  automatic_upgrade_enabled  = true
  tags                       = local.tags
}

resource "azurerm_monitor_data_collection_rule_association" "main" {
  for_each = var.data_collection_rule_ids

  name                    = "${var.name}-${each.key}"
  target_resource_id      = azurerm_linux_virtual_machine.main.id
  data_collection_rule_id = each.value
  description             = "Managed by Terraform (ts_exit_node). Deleting this association stops ${each.key} data collection from this VM."
}
