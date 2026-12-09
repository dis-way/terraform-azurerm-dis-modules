variable "azurerm_resource_group_aso_name" {
  description = "The name of the Azure Service Operators Resource Group."
  type        = string
  default     = ""

}

variable "azurerm_user_assigned_identity_name" {
  description = "The name of the Azure Service Operators User Assigned Managed Identity."
  type        = string
  default     = ""
}

variable "azurerm_subscription_id" {
  description = "The Azure Subscription ID where the Azure Service Operators User Assigned Managed Identity will be created."
  type        = string
}

variable "prefix" {
  description = "A prefix to be used for naming resources."
  type        = string
}

variable "environment" {
  description = "The environment for which the Azure Service Operators User Assigned Managed Identity is being created."
  type        = string
}

variable "location" {
  description = "The Azure region where the resources will be created."
  default     = "norwayeast"
  type        = string
}

variable "azurerm_kubernetes_cluster_id" {
  description = "The ID of the AKS cluster where the Azure Service Operator will be deployed."
  type        = string
}

variable "azurerm_kubernetes_cluster_oidc_issuer_url" {
  description = "The OIDC issuer URL of the AKS cluster."
  type        = string
}

variable "azurerm_kubernetes_workpool_vnet_id" {
  description = "The ID of the vnet where the aks workpools nodes are deployed. Needed to grant aso permissions"
  type        = string
}

variable "aso_namespace" {
  description = "The namespace where the Azure Service Operator will be deployed."
  type        = string
  default     = "azureserviceoperator-system"
}

variable "aso_service_account_name" {
  description = "The name of the service account for the Azure Service Operator."
  type        = string
  default     = "azureserviceoperator-system"
}

variable "aso_crd_pattern" {
  description = "The pattern for the Azure Service Operator Custom Resource Definitions (CRDs)."
  type        = string
  default     = "managedidentity.azure.com/*;authorization.azure.com/*;dbforpostgresql.azure.com/*;network.azure.com/*;insights.azure.com/*;keyvault.azure.com/*;servicebus.azure.com/*;storage.azure.com/*"
}

variable "tags" {
  description = "A map of tags to assign to the Azure Service Operators User Assigned Managed Identity."
  type        = map(string)
  default     = {}
}

variable "flux_release_tag" {
  description = "The release tag for the Flux configuration."
  type        = string
  default     = "latest"
}

variable "dis_resource_group_id" {
  description = "The resource group ID where the Azure Service Operator resources will be created."
  type        = string
  default     = ""
  validation {
    condition     = length(var.dis_resource_group_id) > 0
    error_message = "You must provide a value for dis_resource_group_id."
  }
}

variable "aks_vnet_ipv4_cidr" {
  type        = string
  description = "AKS VNet IPv4 CIDR"
}

variable "aks_vnet_ipv6_cidr" {
  type        = string
  description = "AKS VNet IPv6 CIDR"
}

variable "aso_delegatable_role_definition_ids" {
  description = "Built-in Azure role definition GUIDs the ASO identity may assign/remove via a constrained Role Based Access Control Administrator grant. Used by dis-pgsql to grant debug-level Reader on Flexible Servers, by dis-messaging to grant Data Sender and Data Receiver on queues, and by dis-blob to grant Storage Blob Data Reader and Storage Blob Data Contributor on containers and Storage Blob Delegator on storage accounts, without the identity gaining general role-assignment power. Set to [] to disable the delegation."
  type        = list(string)
  default = [
    "acdd72a7-3385-48ef-bd42-f606fba81ae7", # Reader
    "69a216fc-b8fb-44d8-bc22-1f3c2cd27a39", # Azure Service Bus Data Sender
    "4f6d3b9b-027b-4f4c-9142-0e5a2a2247e0", # Azure Service Bus Data Receiver
    "2a2b9908-6ea1-4ae2-8e65-a410df84e7d1", # Storage Blob Data Reader
    "ba92f5b4-2d11-453d-a403-e96b0029c9fe", # Storage Blob Data Contributor
    "db58b8e5-c6ad-4a2a-8342-4190687cbf4a", # Storage Blob Delegator
  ]

  validation {
    condition = alltrue([
      for id in var.aso_delegatable_role_definition_ids :
      can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", trimspace(id)))
    ])
    error_message = "Each aso_delegatable_role_definition_ids entry must be a role definition GUID (e.g. acdd72a7-3385-48ef-bd42-f606fba81ae7)."
  }
}

variable "aso_service_endpoint_subnet_ids" {
  description = "Resource IDs of subnets outside the AKS virtual network that storage accounts permit in their virtual network rules, for example the VPN exit node subnet. The ASO identity gets Microsoft.Network/virtualNetworks/subnets/joinViaServiceEndpoint/action on each subnet. The subnets of the AKS virtual network need no entry. Set to [] to grant nothing outside the AKS virtual network."
  type        = list(string)
  default     = []

  validation {
    condition = alltrue([
      for id in var.aso_service_endpoint_subnet_ids :
      can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft\\.Network/virtualNetworks/[^/]+/subnets/[^/]+$", id))
    ])
    error_message = "Each aso_service_endpoint_subnet_ids entry must be a subnet resource ID (/subscriptions/<id>/resourceGroups/<name>/providers/Microsoft.Network/virtualNetworks/<name>/subnets/<name>)."
  }
}
