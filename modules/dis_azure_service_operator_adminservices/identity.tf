resource "azurerm_resource_group" "aso_rg" {
  name     = var.azurerm_resource_group_aso_name != "" ? var.azurerm_resource_group_aso_name : "${var.prefix}-${var.environment}-aso-rg"
  location = var.location
  tags     = var.tags
}

resource "azurerm_user_assigned_identity" "aso_identity" {
  name                = var.azurerm_user_assigned_identity_name != "" ? var.azurerm_user_assigned_identity_name : "aso-identity-${var.prefix}-${var.environment}"
  resource_group_name = azurerm_resource_group.aso_rg.name
  location            = azurerm_resource_group.aso_rg.location
  tags                = var.tags
}

resource "azurerm_federated_identity_credential" "aso_fic" {
  name                      = "aso-aks-${var.prefix}-${var.environment}"
  audience                  = ["api://AzureADTokenExchange"]
  issuer                    = var.azurerm_kubernetes_cluster_oidc_issuer_url
  subject                   = "system:serviceaccount:${var.aso_namespace}:${var.aso_service_account_name}"
  user_assigned_identity_id = azurerm_user_assigned_identity.aso_identity.id
}

resource "azurerm_role_definition" "user_assigned_identity_role_dis_rg" {
  name        = "dis-aso-rg-admin-${var.prefix}-${var.environment}"
  scope       = var.dis_resource_group_id
  description = "Role for Dis deployed Azure Service Operator to manage resources in the specified resource group."

  permissions {
    actions = [
      "Microsoft.ManagedIdentity/userAssignedIdentities/read",
      "Microsoft.ManagedIdentity/userAssignedIdentities/write",
      "Microsoft.ManagedIdentity/userAssignedIdentities/delete",
      "Microsoft.ManagedIdentity/userAssignedIdentities/federatedIdentityCredentials/read",
      "Microsoft.ManagedIdentity/userAssignedIdentities/federatedIdentityCredentials/write",
      "Microsoft.ManagedIdentity/userAssignedIdentities/federatedIdentityCredentials/delete",
      "Microsoft.ManagedIdentity/userAssignedIdentities/revokeTokens/action",
      "Microsoft.DBforPostgreSQL/flexibleServers/read",
      "Microsoft.DBforPostgreSQL/flexibleServers/write",
      "Microsoft.DBforPostgreSQL/flexibleServers/delete",
      "Microsoft.DBforPostgreSQL/flexibleServers/databases/read",
      "Microsoft.DBforPostgreSQL/flexibleServers/databases/write",
      "Microsoft.DBforPostgreSQL/flexibleServers/databases/delete",
      "Microsoft.DBforPostgreSQL/flexibleServers/administrators/read",
      "Microsoft.DBforPostgreSQL/flexibleServers/administrators/write",
      "Microsoft.DBforPostgreSQL/flexibleServers/administrators/delete",
      "Microsoft.DBforPostgreSQL/flexibleServers/virtualendpoints/read",
      "Microsoft.DBforPostgreSQL/flexibleServers/virtualendpoints/write",
      "Microsoft.DBforPostgreSQL/flexibleServers/virtualendpoints/delete",
      "Microsoft.DBforPostgreSQL/flexibleServers/configurations/read",
      "Microsoft.DBforPostgreSQL/flexibleServers/configurations/write",
      "Microsoft.Network/privateDnsZones/read",
      "Microsoft.Network/privateDnsZones/write",
      "Microsoft.Network/privateDnsZones/delete",
      # Azure needs the join action to link a flexible server to its private DNS zone.
      "Microsoft.Network/privateDnsZones/join/action",
      "Microsoft.Network/privateDnsZones/virtualNetworkLinks/read",
      "Microsoft.Network/privateDnsZones/virtualNetworkLinks/write",
      "Microsoft.Network/privateDnsZones/virtualNetworkLinks/delete",
      "Microsoft.Network/virtualNetworks/join/action",
      "Microsoft.Network/virtualNetworks/subnets/join/action",
      "Microsoft.Insights/diagnosticSettings/read",
      "Microsoft.Insights/diagnosticSettings/write",
      "Microsoft.Insights/diagnosticSettings/delete",
      "Microsoft.KeyVault/vaults/read",
      "Microsoft.KeyVault/vaults/write",
      "Microsoft.KeyVault/vaults/delete",
      "Microsoft.ServiceBus/namespaces/read",
      "Microsoft.ServiceBus/namespaces/queues/read",
      "Microsoft.ServiceBus/namespaces/queues/write",
      "Microsoft.ServiceBus/namespaces/queues/delete",
      "Microsoft.Storage/storageAccounts/read",
      "Microsoft.Storage/storageAccounts/write",
      "Microsoft.Storage/storageAccounts/delete",
      "Microsoft.Storage/storageAccounts/blobServices/read",
      "Microsoft.Storage/storageAccounts/blobServices/write",
      "Microsoft.Storage/storageAccounts/blobServices/containers/read",
      "Microsoft.Storage/storageAccounts/blobServices/containers/write",
      "Microsoft.Storage/storageAccounts/blobServices/containers/delete",
      # ASO uses these actions for the backup instances of DIS DB servers.
      # The role has no delete, backup, restore or stop action for them.
      # Terraform manages the vault and the policy.
      "Microsoft.DataProtection/backupVaults/read",
      "Microsoft.DataProtection/backupVaults/operationStatus/read",
      "Microsoft.DataProtection/backupVaults/backupPolicies/read",
      "Microsoft.DataProtection/backupVaults/backupInstances/read",
      "Microsoft.DataProtection/backupVaults/backupInstances/write",
      "Microsoft.DataProtection/backupVaults/backupInstances/operationResults/read",
      "Microsoft.DataProtection/locations/operationStatus/read",
      "Microsoft.DataProtection/locations/operationResults/read",
      "Microsoft.Authorization/*/read",
    ]
    not_actions = []
  }

  assignable_scopes = [
    var.dis_resource_group_id
  ]

}

resource "azurerm_role_assignment" "aso_contrib_role_assignment" {
  scope              = var.dis_resource_group_id
  role_definition_id = azurerm_role_definition.user_assigned_identity_role_dis_rg.role_definition_resource_id
  principal_id       = azurerm_user_assigned_identity.aso_identity.principal_id
}

resource "azurerm_role_assignment" "aso_key_vault_data_access_admin_role_assignment" {
  scope                = var.dis_resource_group_id
  role_definition_name = "Key Vault Data Access Administrator"
  principal_id         = azurerm_user_assigned_identity.aso_identity.principal_id
}

# dis-blob grants this role for role: writer on a container. It is Storage Blob Data
# Contributor without containers/delete, so an app cannot delete its container.
resource "azurerm_role_definition" "dis_blob_writer" {
  name               = "dis-aso-blob-writer-${var.prefix}-${var.environment}"
  role_definition_id = var.dis_blob_writer_role_definition_id != "" ? var.dis_blob_writer_role_definition_id : null
  scope              = var.dis_resource_group_id
  description        = "Role that dis-blob grants for role: writer on a container. It permits the read, the write and the delete of blobs. It does not permit the delete of the container."

  permissions {
    actions = [
      "Microsoft.Storage/storageAccounts/blobServices/containers/read",
      "Microsoft.Storage/storageAccounts/blobServices/containers/write",
      "Microsoft.Storage/storageAccounts/blobServices/generateUserDelegationKey/action",
    ]
    not_actions = []
    data_actions = [
      "Microsoft.Storage/storageAccounts/blobServices/containers/blobs/delete",
      "Microsoft.Storage/storageAccounts/blobServices/containers/blobs/read",
      "Microsoft.Storage/storageAccounts/blobServices/containers/blobs/write",
      "Microsoft.Storage/storageAccounts/blobServices/containers/blobs/move/action",
      "Microsoft.Storage/storageAccounts/blobServices/containers/blobs/add/action",
    ]
    not_data_actions = []
  }

  assignable_scopes = [
    var.dis_resource_group_id
  ]
}

locals {
  # The count of the delegation below reads only the input, so [] still disables it.
  aso_delegatable_role_ids_csv = join(", ", concat(
    [for id in var.aso_delegatable_role_definition_ids : trimspace(id)],
    [azurerm_role_definition.dis_blob_writer.role_definition_id],
  ))
}

# ABAC-constrained delegation: ASO may assign/remove only the allowlisted roles.
resource "azurerm_role_assignment" "aso_constrained_role_delegation" {
  count                = length(var.aso_delegatable_role_definition_ids) > 0 ? 1 : 0
  scope                = var.dis_resource_group_id
  role_definition_name = "Role Based Access Control Administrator"
  principal_id         = azurerm_user_assigned_identity.aso_identity.principal_id
  condition_version    = "2.0"
  condition = format(
    "((!(ActionMatches{'Microsoft.Authorization/roleAssignments/write'})) OR (@Request[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAnyValues:GuidEquals {%s})) AND ((!(ActionMatches{'Microsoft.Authorization/roleAssignments/delete'})) OR (@Resource[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAnyValues:GuidEquals {%s}))",
    local.aso_delegatable_role_ids_csv,
    local.aso_delegatable_role_ids_csv,
  )
}

resource "azurerm_role_definition" "user_assigned_identity_role_dis_aks_vnet" {
  name        = "dis-aso-vnet-join-${var.prefix}-${var.environment}"
  scope       = var.azurerm_kubernetes_workpool_vnet_id
  description = "Role for Dis deployed Azure Service Operator to manage aks vnet."

  permissions {
    actions = [
      "Microsoft.Network/virtualNetworks/join/action",
      # Azure Storage checks this action on each subnet of a storage account virtual network rule.
      "Microsoft.Network/virtualNetworks/subnets/joinViaServiceEndpoint/action",
      "Microsoft.Authorization/*/read",
    ]
    not_actions = []
  }

  assignable_scopes = [
    var.azurerm_kubernetes_workpool_vnet_id
  ]

}

resource "azurerm_role_assignment" "aso_aks_vnet_role_assignment" {
  scope              = var.azurerm_kubernetes_workpool_vnet_id
  role_definition_id = azurerm_role_definition.user_assigned_identity_role_dis_aks_vnet.role_definition_resource_id
  principal_id       = azurerm_user_assigned_identity.aso_identity.principal_id
}

# The firewall of a storage account permits subnets outside the AKS vnet, such as the
# VPN exit node subnet. Azure Storage checks this action on each permitted subnet.
# The subnets do not change, and they can be in another subscription.
resource "azurerm_role_definition" "user_assigned_identity_role_service_endpoint_subnets" {
  count       = length(var.aso_service_endpoint_subnet_ids) > 0 ? 1 : 0
  name        = "dis-aso-subnet-endpoint-join-${var.prefix}-${var.environment}"
  scope       = var.aso_service_endpoint_subnet_ids[0]
  description = "Role for Dis deployed Azure Service Operator to permit these subnets in the firewall of storage accounts. It changes no subnet."

  permissions {
    actions = [
      "Microsoft.Network/virtualNetworks/subnets/joinViaServiceEndpoint/action",
    ]
    not_actions = []
  }

  assignable_scopes = var.aso_service_endpoint_subnet_ids
}

resource "azurerm_role_assignment" "aso_service_endpoint_subnet_role_assignment" {
  count = length(var.aso_service_endpoint_subnet_ids)
  scope = var.aso_service_endpoint_subnet_ids[count.index]
  # Azure returns the role definition ID with the subscription of the assignment scope.
  role_definition_id = format(
    "/subscriptions/%s/providers/Microsoft.Authorization/roleDefinitions/%s",
    split("/", var.aso_service_endpoint_subnet_ids[count.index])[2],
    azurerm_role_definition.user_assigned_identity_role_service_endpoint_subnets[0].role_definition_id,
  )
  principal_id = azurerm_user_assigned_identity.aso_identity.principal_id
}
