# dis_pgsql_backup

Creates the static parts of the long-term backup for DIS DB servers. These are the Azure PostgreSQL flexible servers that the dis-pgsql operator creates in the DIS resource group of a cluster.

The module creates:

- One Data Protection backup vault with geo-redundant storage and a system-assigned identity. Soft delete is on with 14 days. Cross Region Restore and immutability are off.
- One backup policy. It makes one backup each week. The vault keeps each copy for 12 months by default.
- Two role assignments for the vault identity on the DIS resource group: Reader and PostgreSQL Flexible Server Long Term Retention Backup Role.

The module creates no backup instance. The dis-pgsql operator creates one backup instance for each `prod` server through Azure Service Operator. Give the output `backup_policy_id` to the operator.

The vault must be in the DIS resource group of the cluster (`module.aks.dis_resource_group_id`). The custom role of Azure Service Operator is scoped to that group. The vault must be in the region of the servers.

The vault has `prevent_destroy`. A new `name` or `location` replaces the vault, and Terraform refuses that plan.

Azure cannot change a policy in place. For a new `backup_start_time` or `retention_duration`, Terraform deletes the policy and then creates a new one. A new `retention_duration` also changes the policy name and the policy ID. Not verified: the Microsoft documentation does not say if Azure refuses to delete a policy that a backup instance uses.

## Usage

```hcl
module "dis_pgsql_backup" {
  source = "git::https://github.com/dis-way/terraform-azurerm-dis-modules.git//modules/dis_pgsql_backup?ref=<version>"

  name              = "${var.team_name}-${var.environment}-pgsql-bv"
  location          = "swedencentral" # region of the DIS DB servers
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
| <a name="input_backup_start_time"></a> [backup\_start\_time](#input\_backup\_start\_time) | ISO 8601 anchor for the weekly backup. It sets the weekday and the time of day. The default is a Wednesday at 01:00 UTC. The dis-pgsql operator sets the maintenance window of each server to Sunday at 03:00, and Wednesday is three days from that window. A failed backup is then visible on a work day. | `string` | `"2026-12-16T01:00:00+00:00"` | no |
| <a name="input_location"></a> [location](#input\_location) | Azure region of the vault. It must be the region of the DIS DB servers. | `string` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | Name of the Data Protection backup vault. | `string` | n/a | yes |
| <a name="input_resource_group_id"></a> [resource\_group\_id](#input\_resource\_group\_id) | ID of the DIS resource group of the cluster. It holds the vault and the DIS DB servers. | `string` | n/a | yes |
| <a name="input_retention_duration"></a> [retention\_duration](#input\_retention\_duration) | ISO 8601 duration that the vault keeps each copy (e.g. P12M). | `string` | `"P12M"` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to the vault. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_backup_policy_id"></a> [backup\_policy\_id](#output\_backup\_policy\_id) | ID of the weekly backup policy. The dis-pgsql operator sets it on each backup instance. |
| <a name="output_vault_id"></a> [vault\_id](#output\_vault\_id) | ID of the Data Protection backup vault. |
