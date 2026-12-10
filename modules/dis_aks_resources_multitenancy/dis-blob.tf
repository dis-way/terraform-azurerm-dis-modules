# dis-way/terraform-azurerm-dis-modules#113 reports that Azure changes an empty substitute
# value to null, and that Flux rejects null. So the module omits the three optional keys
# when they are empty. Flux substitutes an unset variable with "".
locals {
  dis_blob_substitute = merge(
    {
      DISBLOB_AZURE_SUBSCRIPTION_ID = var.subscription_id
      DISBLOB_AZURE_TENANT_ID       = var.tenant_id
      DISBLOB_RESOURCE_GROUP        = var.dis_resource_group_name
      DISBLOB_LOCATION              = var.dis_blob_location
      DISBLOB_ENV                   = var.dis_blob_environment
      DISBLOB_AKS_SUBNET_IDS        = var.dis_blob_aks_subnet_ids
      DISBLOB_BASE_TAGS             = jsonencode(var.base_tags)
    },
    var.enable_dis_blob_vpn_exit_node_subnet ? { DISBLOB_VPN_EXIT_NODE_SUBNET_ID = var.dis_blob_vpn_exit_node_subnet_id } : {},
    var.dis_blob_default_redundancy != "" ? { DISBLOB_DEFAULT_REDUNDANCY = var.dis_blob_default_redundancy } : {},
    var.dis_blob_max_accounts_per_namespace != "" ? { DISBLOB_MAX_ACCOUNTS_PER_NAMESPACE = var.dis_blob_max_accounts_per_namespace } : {},
  )
}

# The operator watches ApplicationIdentity, so it needs the CRD of dis-identity at start-up.
# It has no admission webhook and no cert-manager objects, so it does not wait for
# cert-manager. The dis_azure_service_operator modules install ASO, which it also needs.
resource "azapi_resource" "dis_blob_operator" {
  depends_on = [azapi_resource.dis_identity_operator]
  count      = var.enable_dis_blob_operator ? 1 : 0
  type       = "Microsoft.KubernetesConfiguration/fluxConfigurations@2024-11-01"
  name       = "dis-blob"
  parent_id  = var.azurerm_kubernetes_cluster_id
  body = {
    properties = {
      kustomizations = {
        dis-blob = {
          force = false
          path  = "./multitenancy/"
          postBuild = {
            substitute = local.dis_blob_substitute
          }
          prune                  = false
          retryIntervalInSeconds = 300
          syncIntervalInSeconds  = 3600
          timeoutInSeconds       = 300
          wait                   = true
        }
      }
      ociRepository = {
        insecure = false
        repositoryRef = {
          tag = var.flux_release_tag
        }
        syncIntervalInSeconds = 300
        timeoutInSeconds      = 300
        url                   = "oci://altinncr.azurecr.io/manifests/infra/dis-blob"
        useWorkloadIdentity   = true
      }
      namespace                  = "platform-system"
      reconciliationWaitDuration = "PT5M"
      waitForReconciliation      = true
      sourceKind                 = "OCIRepository"
    }
  }
}
