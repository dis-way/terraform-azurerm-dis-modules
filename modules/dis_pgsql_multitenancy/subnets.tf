locals {
  prefix_length  = tonumber(split("/", var.vnet_address_space)[1])
  new_bits       = 28 - local.prefix_length
  subnet_count   = pow(2, local.new_bits)
  subnet_indices = toset([for i in range(local.subnet_count) : tostring(i)])
}

resource "azurerm_subnet" "postgresql_subnets" {
  for_each                          = local.subnet_indices
  address_prefixes                  = [cidrsubnet(var.vnet_address_space, local.new_bits, tonumber(each.value))]
  name                              = "${var.name}-subnet-${each.value}"
  resource_group_name               = var.resource_group_name
  virtual_network_name              = azurerm_virtual_network.postgresql.name
  private_endpoint_network_policies = "Enabled"

  service_endpoint {
    service = "Microsoft.Storage"
  }

  delegation {
    name = "postgresql-delegation"
    service_delegation {
      name    = "Microsoft.DBforPostgreSQL/flexibleServers"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }

  lifecycle {
    # This subnet is in the vnet of this module.
    # The subnet refers to the vnet by name, not by ID.
    # A new location replaces the vnet, but the name stays the same.
    # Terraform then finds no change for the subnet.
    # Azure deletes the subnet together with the old vnet.
    # This setting replaces the subnet when Terraform replaces the vnet.
    # Refer to the ID attribute only.
    # A reference to the full resource also replaces the subnet when a tag of the vnet changes.
    replace_triggered_by = [azurerm_virtual_network.postgresql.id]
  }
}
