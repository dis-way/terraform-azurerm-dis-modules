# The settings of the operator. The package reads them from the dis-system Key Vault into
# the Secrets dis-blob-vars and dis-blob-optional-vars. azurerm does not accept "" as a
# secret value, so an optional key is omitted when it is not set. The VPN subnet key
# follows its flag. The other two follow their values, which must be literal.
locals {
  dis_blob_vars = merge(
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

  # Key Vault secret: dis-blob-<variable in kebab-case>, for example
  # dis-blob-disblob-location.
  dis_blob_secrets = {
    for variable, value in local.dis_blob_vars :
    "dis-blob-${lower(replace(variable, "_", "-"))}" => value
  }
}

# Its own resource, not part of flux-substitute-secrets.tf, so dis_blob_operator depends
# on these secrets only.
resource "azurerm_key_vault_secret" "dis_blob" {
  for_each     = var.enable_dis_blob_operator ? toset(keys(local.dis_blob_secrets)) : toset([])
  name         = each.value
  value        = local.dis_blob_secrets[each.value]
  key_vault_id = var.dis_system_kv_id
}

# The operator watches ApplicationIdentity, so it needs the CRD of dis-identity at start-up.
# It has no admission webhook and no cert-manager objects, so it does not wait for
# cert-manager. The dis_azure_service_operator modules install ASO, which it also needs.
resource "azapi_resource" "dis_blob_operator" {
  depends_on = [
    azapi_resource.dis_identity_operator,
    # dis-system-store in platform-system. dependsOn cannot cross configurations.
    azapi_resource.external_secrets_operator,
    # Read by multitenancy/secrets.
    azurerm_key_vault_secret.dis_blob,
  ]
  count     = var.enable_dis_blob_operator ? 1 : 0
  type      = "Microsoft.KubernetesConfiguration/fluxConfigurations@2024-11-01"
  name      = "dis-blob"
  parent_id = var.azurerm_kubernetes_cluster_id
  body = {
    properties = {
      # AKS names each Kustomization <configuration>-<key>, at most 62 characters:
      # dis-blob-secrets and dis-blob-dis-blob.
      kustomizations = {
        # ExternalSecrets for dis-blob-vars and dis-blob-optional-vars in platform-system,
        # from dis-system-store.
        secrets = {
          force                  = false
          path                   = "./multitenancy/secrets/"
          prune                  = false
          retryIntervalInSeconds = 300
          syncIntervalInSeconds  = 3600
          timeoutInSeconds       = 300
          wait                   = true
        }
        # The Flux Kustomization dis-blob-operator reads both Secrets with substituteFrom,
        # so this kustomization has no postBuild.
        dis-blob = {
          dependsOn              = ["secrets"]
          force                  = false
          path                   = "./multitenancy/"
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
