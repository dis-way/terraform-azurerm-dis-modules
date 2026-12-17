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
