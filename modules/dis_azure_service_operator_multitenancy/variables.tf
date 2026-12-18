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
  description = "Built-in Azure role definition GUIDs that the ASO identity can assign and remove through a constrained Role Based Access Control Administrator grant. The identity gets no general right to assign roles. dis-pgsql grants debug-level Reader on Flexible Servers. dis-messaging grants Data Sender and Data Receiver on queues. dis-blob grants Storage Blob Data Reader on containers and Storage Blob Delegator on storage accounts. When the list is not empty, the identity can also assign the custom blob writer role of this module. dis-blob grants that role on containers. Set to [] to disable the delegation."
  type        = list(string)
  default = [
    "acdd72a7-3385-48ef-bd42-f606fba81ae7", # Reader
    "69a216fc-b8fb-44d8-bc22-1f3c2cd27a39", # Azure Service Bus Data Sender
    "4f6d3b9b-027b-4f4c-9142-0e5a2a2247e0", # Azure Service Bus Data Receiver
    "2a2b9908-6ea1-4ae2-8e65-a410df84e7d1", # Storage Blob Data Reader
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
  description = "Resource IDs of subnets outside the AKS virtual network that storage accounts permit in their virtual network rules, for example the VPN exit node subnet. The ASO identity gets Microsoft.Network/virtualNetworks/subnets/joinViaServiceEndpoint/action on each subnet. The subnets of the AKS virtual network need no entry. Each subnet must be in the Entra tenant of the ASO identity. The Terraform principal needs permission to write role definitions and role assignments on each subnet, and to read role definitions in the subscription of each subnet. Set to [] to grant nothing outside the AKS virtual network."
  type        = list(string)
  default     = []

  # azurerm_role_definition refuses a scope that does not start with lowercase /subscriptions/.
  validation {
    condition = alltrue([
      for id in var.aso_service_endpoint_subnet_ids :
      can(regex("^/subscriptions/[^/]+/(?i:resourceGroups)/[^/]+/(?i:providers/Microsoft\\.Network/virtualNetworks)/[^/]+/(?i:subnets)/[^/]+$", id))
    ])
    error_message = "Each aso_service_endpoint_subnet_ids entry must be a subnet resource ID (/subscriptions/<id>/resourceGroups/<name>/providers/Microsoft.Network/virtualNetworks/<name>/subnets/<name>)."
  }

  validation {
    condition     = length(distinct([for id in var.aso_service_endpoint_subnet_ids : lower(id)])) == length(var.aso_service_endpoint_subnet_ids)
    error_message = "aso_service_endpoint_subnet_ids must not contain the same subnet twice."
  }
}

variable "dis_blob_writer_role_definition_id" {
  description = "Optional GUID of the custom blob writer role, in lower case. Empty means that Terraform generates the GUID. Set it when the caller must know the GUID before the role exists, for example to give it to dis_aks_resources_multitenancy in the same apply. Do not change it after the first apply, because Terraform then replaces the role."
  type        = string
  default     = ""

  validation {
    condition     = var.dis_blob_writer_role_definition_id == "" || can(regex("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", var.dis_blob_writer_role_definition_id))
    error_message = "dis_blob_writer_role_definition_id must be empty or a GUID in lower case."
  }
}
