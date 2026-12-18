### Minimal usage example
This module provisions the Azure resources needed for running Azure Service Operator (ASO) in AKS using workload identity, and configures ASO deployment via an AKS Flux configuration (OCI source).

It targets the **adminservices** platform layout — the `base` ASO manifests deployed through the `flux-system` namespace (the counterpart to `dis_azure_service_operator_multitenancy`, which uses the `multitenancy` overlay in `platform-system`). The ASO managed identity is granted a role that includes `Microsoft.DBforPostgreSQL/flexibleServers/configurations/write`, so the operator can manage flexible server configurations.

```hcl
module "dis_azure_service_operator" {
  source = "./modules/dis_azure_service_operator_adminservices"

  # Required identifiers
  prefix      = "admin"
  environment = "test"

  # Azure / AKS
  azurerm_subscription_id                    = data.azurerm_client_config.current.subscription_id
  azurerm_kubernetes_cluster_id              = module.aks.azurerm_kubernetes_cluster_id
  azurerm_kubernetes_cluster_oidc_issuer_url = module.aks.aks_oidc_issuer_url
  azurerm_kubernetes_workpool_vnet_id        = module.aks.aks_vnet_id

  # Resource group where ASO-managed resources should be created
  dis_resource_group_id = module.aks.dis_resource_group_id

  # Optional
  location         = "norwayeast"
  flux_release_tag = "latest"
  tags = {
    Environment = "test"
    ManagedBy   = "terraform"
  }
}
```
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_azapi"></a> [azapi](#requirement\_azapi) | >= 2.3.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | >= 5.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_azapi"></a> [azapi](#provider\_azapi) | >= 2.3.0 |
| <a name="provider_azurerm"></a> [azurerm](#provider\_azurerm) | >= 5.0.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [azapi_resource.aso](https://registry.terraform.io/providers/Azure/azapi/latest/docs/resources/resource) | resource |
| [azurerm_federated_identity_credential.aso_fic](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/federated_identity_credential) | resource |
| [azurerm_resource_group.aso_rg](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/resource_group) | resource |
| [azurerm_role_assignment.aso_aks_vnet_role_assignment](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_role_assignment.aso_constrained_role_delegation](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_role_assignment.aso_contrib_role_assignment](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_role_assignment.aso_key_vault_data_access_admin_role_assignment](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_role_assignment.aso_service_endpoint_subnet_role_assignment](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_role_definition.dis_blob_writer](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_definition) | resource |
| [azurerm_role_definition.user_assigned_identity_role_dis_aks_vnet](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_definition) | resource |
| [azurerm_role_definition.user_assigned_identity_role_dis_rg](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_definition) | resource |
| [azurerm_role_definition.user_assigned_identity_role_service_endpoint_subnets](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_definition) | resource |
| [azurerm_user_assigned_identity.aso_identity](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/user_assigned_identity) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_aso_crd_pattern"></a> [aso\_crd\_pattern](#input\_aso\_crd\_pattern) | The pattern for the Azure Service Operator Custom Resource Definitions (CRDs). | `string` | `"managedidentity.azure.com/*;authorization.azure.com/*;dbforpostgresql.azure.com/*;network.azure.com/*;insights.azure.com/*;keyvault.azure.com/*;servicebus.azure.com/*;storage.azure.com/*;dataprotection.azure.com/*"` | no |
| <a name="input_aso_delegatable_role_definition_ids"></a> [aso\_delegatable\_role\_definition\_ids](#input\_aso\_delegatable\_role\_definition\_ids) | Built-in Azure role definition GUIDs that the ASO identity can assign and remove through a constrained Role Based Access Control Administrator grant. The identity gets no general right to assign roles. dis-pgsql grants debug-level Reader on Flexible Servers. dis-messaging grants Data Sender and Data Receiver on queues. dis-blob grants Storage Blob Data Reader on containers and Storage Blob Delegator on storage accounts. When the list is not empty, the identity can also assign the custom blob writer role of this module. dis-blob grants that role on containers. Set to [] to disable the delegation. | `list(string)` | <pre>[<br/>  "acdd72a7-3385-48ef-bd42-f606fba81ae7",<br/>  "69a216fc-b8fb-44d8-bc22-1f3c2cd27a39",<br/>  "4f6d3b9b-027b-4f4c-9142-0e5a2a2247e0",<br/>  "2a2b9908-6ea1-4ae2-8e65-a410df84e7d1",<br/>  "db58b8e5-c6ad-4a2a-8342-4190687cbf4a"<br/>]</pre> | no |
| <a name="input_aso_namespace"></a> [aso\_namespace](#input\_aso\_namespace) | The namespace where the Azure Service Operator will be deployed. | `string` | `"azureserviceoperator-system"` | no |
| <a name="input_aso_service_account_name"></a> [aso\_service\_account\_name](#input\_aso\_service\_account\_name) | The name of the service account for the Azure Service Operator. | `string` | `"azureserviceoperator-system"` | no |
| <a name="input_aso_service_endpoint_subnet_ids"></a> [aso\_service\_endpoint\_subnet\_ids](#input\_aso\_service\_endpoint\_subnet\_ids) | Resource IDs of subnets outside the AKS virtual network that storage accounts permit in their virtual network rules, for example the VPN exit node subnet. The ASO identity gets Microsoft.Network/virtualNetworks/subnets/joinViaServiceEndpoint/action on each subnet. The subnets of the AKS virtual network need no entry. Each subnet must be in the Entra tenant of the ASO identity. The Terraform principal needs permission to write role definitions and role assignments on each subnet, and to read role definitions in the subscription of each subnet. Set to [] to grant nothing outside the AKS virtual network. | `list(string)` | `[]` | no |
| <a name="input_azurerm_kubernetes_cluster_id"></a> [azurerm\_kubernetes\_cluster\_id](#input\_azurerm\_kubernetes\_cluster\_id) | The ID of the AKS cluster where the Azure Service Operator will be deployed. | `string` | n/a | yes |
| <a name="input_azurerm_kubernetes_cluster_oidc_issuer_url"></a> [azurerm\_kubernetes\_cluster\_oidc\_issuer\_url](#input\_azurerm\_kubernetes\_cluster\_oidc\_issuer\_url) | The OIDC issuer URL of the AKS cluster. | `string` | n/a | yes |
| <a name="input_azurerm_kubernetes_workpool_vnet_id"></a> [azurerm\_kubernetes\_workpool\_vnet\_id](#input\_azurerm\_kubernetes\_workpool\_vnet\_id) | The ID of the vnet where the aks workpools nodes are deployed. Needed to grant aso permissions | `string` | n/a | yes |
| <a name="input_azurerm_resource_group_aso_name"></a> [azurerm\_resource\_group\_aso\_name](#input\_azurerm\_resource\_group\_aso\_name) | The name of the Azure Service Operators Resource Group. | `string` | `""` | no |
| <a name="input_azurerm_subscription_id"></a> [azurerm\_subscription\_id](#input\_azurerm\_subscription\_id) | The Azure Subscription ID where the Azure Service Operators User Assigned Managed Identity will be created. | `string` | n/a | yes |
| <a name="input_azurerm_user_assigned_identity_name"></a> [azurerm\_user\_assigned\_identity\_name](#input\_azurerm\_user\_assigned\_identity\_name) | The name of the Azure Service Operators User Assigned Managed Identity. | `string` | `""` | no |
| <a name="input_dis_blob_writer_role_definition_id"></a> [dis\_blob\_writer\_role\_definition\_id](#input\_dis\_blob\_writer\_role\_definition\_id) | Optional GUID of the custom blob writer role, in lower case. Empty means that Terraform generates the GUID. Set it when the caller must know the GUID before the role exists, for example to give it to dis\_aks\_resources\_multitenancy in the same apply. Do not change it after the first apply, because Terraform then replaces the role. | `string` | `""` | no |
| <a name="input_dis_resource_group_id"></a> [dis\_resource\_group\_id](#input\_dis\_resource\_group\_id) | The resource group ID where the Azure Service Operator resources will be created. | `string` | `""` | no |
| <a name="input_environment"></a> [environment](#input\_environment) | The environment for which the Azure Service Operators User Assigned Managed Identity is being created. | `string` | n/a | yes |
| <a name="input_flux_release_tag"></a> [flux\_release\_tag](#input\_flux\_release\_tag) | The release tag for the Flux configuration. | `string` | `"latest"` | no |
| <a name="input_location"></a> [location](#input\_location) | The Azure region where the resources will be created. | `string` | `"norwayeast"` | no |
| <a name="input_prefix"></a> [prefix](#input\_prefix) | A prefix to be used for naming resources. | `string` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | A map of tags to assign to the Azure Service Operators User Assigned Managed Identity. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_azurerm_user_assigned_identity_principal_id"></a> [azurerm\_user\_assigned\_identity\_principal\_id](#output\_azurerm\_user\_assigned\_identity\_principal\_id) | The principal ID of the Azure Service Operator User Assigned Managed Identity. |
| <a name="output_dis_blob_writer_role_definition_id"></a> [dis\_blob\_writer\_role\_definition\_id](#output\_dis\_blob\_writer\_role\_definition\_id) | The GUID of the custom blob writer role. dis-blob reads it as DISBLOB\_WRITER\_ROLE\_DEFINITION\_ID. |
