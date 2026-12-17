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
