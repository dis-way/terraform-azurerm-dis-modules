# dis_pgsql_backup

This module creates the static parts of the long-term backup for DIS DB servers. These are the Azure PostgreSQL flexible servers that the dis-pgsql operator creates in the DIS resource group of a cluster.

The module has three parts.

- It creates one Data Protection backup vault. The vault has geo-redundant storage and a system-assigned identity. Soft delete is on. Azure keeps deleted backup data for 14 days. Cross Region Restore and immutability are off.
- It creates one backup policy. The policy sets one backup each week. By default, the vault keeps each copy for 12 months.
- It gives the vault identity the Reader role and the PostgreSQL Flexible Server Long Term Retention Backup Role on the DIS resource group.

The module creates no backup instance. The dis-pgsql operator creates one backup instance for each `prod` server through Azure Service Operator. Give the output `backup_policy_id` to the operator.

The vault must be in the DIS resource group of the cluster. The custom role of Azure Service Operator applies only to that group. Use `module.aks.dis_resource_group_id` for `resource_group_id`. The vault must also be in the region of the DIS DB servers.

The vault has `prevent_destroy`. A new `name` or `location` replaces the vault. Terraform stops that plan with an error.

Azure cannot update a backup policy. For a new `backup_start_time` or `retention_duration`, Terraform deletes the policy first. Then it creates a new policy. A new `retention_duration` also changes the policy name and the policy ID. The Microsoft documentation does not say if Azure refuses to delete a policy that a backup instance uses. This point is not verified.

## Usage

```hcl
module "dis_pgsql_backup" {
  source = "git::https://github.com/dis-way/terraform-azurerm-dis-modules.git//modules/dis_pgsql_backup?ref=<version>"

  name              = "${var.team_name}-${var.environment}-pgsql-bv"
  location          = "swedencentral" # This is the region of the DIS DB servers.
  resource_group_id = module.aks.dis_resource_group_id
  tags              = local.tags
}
```
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.8.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | >= 5.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_azurerm"></a> [azurerm](#provider\_azurerm) | >= 5.0.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_data_protection_backup_policy_postgresql_flexible_server.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/data_protection_backup_policy_postgresql_flexible_server) | resource |
| [azurerm_data_protection_backup_vault.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/data_protection_backup_vault) | resource |
| [azurerm_role_assignment.long_term_retention_backup](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_role_assignment.reader](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_backup_start_time"></a> [backup\_start\_time](#input\_backup\_start\_time) | This RFC 3339 time sets the weekday and the time of day of the weekly backup. The default is a Wednesday at 01:00 UTC. The dis-pgsql operator sets the maintenance window of each server to Sunday at 03:00. Wednesday is more than two days from that window in all time zones. Also, a failed backup then occurs on a work day. | `string` | `"2026-12-16T01:00:00+00:00"` | no |
| <a name="input_location"></a> [location](#input\_location) | The module creates the vault in this Azure region. It must be the region of the DIS DB servers. | `string` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | The module gives this name to the Data Protection backup vault. | `string` | n/a | yes |
| <a name="input_resource_group_id"></a> [resource\_group\_id](#input\_resource\_group\_id) | Give the ID of the DIS resource group of the cluster. The module creates the vault in this group. It also gives the vault identity two roles on this group. The DIS DB servers must be in this group. | `string` | n/a | yes |
| <a name="input_retention_duration"></a> [retention\_duration](#input\_retention\_duration) | The vault keeps each copy for this ISO 8601 duration, for example P12M. | `string` | `"P12M"` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | The module applies these tags to the vault. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_backup_policy_id"></a> [backup\_policy\_id](#output\_backup\_policy\_id) | This is the resource ID of the weekly backup policy. The dis-pgsql operator sets it on each backup instance. |
| <a name="output_vault_id"></a> [vault\_id](#output\_vault\_id) | This is the resource ID of the Data Protection backup vault. |
