# dis_aks_resources_multitenancy

Deploys multitenancy platform services onto an AKS cluster: cert-manager, Kyverno, External Secrets Operator, Gateway API CRDs, Linkerd, OpenTelemetry, DIS identity operator, and optionally OpenCost, the DIS PostgreSQL operator, the DIS Vault operator, and the DIS Blob operator.

## Usage

```hcl
module "dis_aks_resources_multitenancy" {
  source = "git::https://github.com/dis-way/terraform-azurerm-dis-modules.git//modules/dis_aks_resources_multitenancy?ref=<version>"

  azurerm_kubernetes_cluster_id        = module.aks.cluster_id
  azurerm_kubernetes_cluster_oidc_issuer_url = module.aks.oidc_issuer_url
  subscription_id                      = var.subscription_id

  aks_node_resource_group  = module.aks.node_resource_group
  aks_vnet_ipv4_cidr       = var.aks_vnet_ipv4_cidr
  aks_vnet_ipv6_cidr       = var.aks_vnet_ipv6_cidr
  aks_public_ipv4_address  = module.aks.pip4_ip_address
  aks_public_ipv6_address  = module.aks.pip6_ip_address
  default_gateway_hostname = var.default_gateway_hostname

  flux_release_tag = var.flux_release_tag

  azurerm_dis_identity_resource_group_id = var.dis_identity_resource_group_id
  dis_identity_target_tenant_id          = var.tenant_id

  otel_amw_write_endpoint = module.dis_monitoring_resources.amw_write_endpoint
  otel_client_id          = module.dis_monitoring_resources.otel_client_id
  otel_kv_uri             = module.dis_monitoring_resources.kv_uri
  otel_tenant_id          = var.tenant_id

  # dis-system Key Vault, read through the dis-system-store SecretStore in platform-system.
  # The dis_system_kv module's defaults (namespace platform-system, service account
  # dis-secret-sync-sa) match the ServiceAccount the ESO multitenancy/post-deploy layer creates.
  tenant_id               = var.tenant_id
  dis_system_kv_client_id = module.dis_system_kv.dis_system_kv_reader_client_id
  dis_system_kv_id        = module.dis_system_kv.dis_system_kv_id
  dis_system_kv_uri       = module.dis_system_kv.dis_system_kv_uri
}
```

## Flux webhook receiver

Set `enable_flux_webhook_receiver = true` to deploy the webhook receiver and select Traefik's `multitenancy-flux-webhook` layer ([RFC 0017](https://github.com/Altinn/altinn-platform/blob/main/rfcs/0017-on-demand-flux-reconcile.md)). It defaults to `false`; disabling it restores the standard Traefik layer and prunes the receiver resources.

Before enabling, release both packages to the `flux_release_tag` ring, set `lb_source_range_dis_edge` and `lb_source_range_dis_edge_ipv6` to the edge cluster's canonical outbound CIDRs (no loopback or `/0`), and provide a non-empty `default_gateway_hostname`. Product receivers using `generic-oidc` require Flux 2.9 or later.

## Central access token

Set `enable_central_accesstoken = true` and `central_accesstoken_kv_uri` to add the `multitenancy/secrets` and `multitenancy/central-accesstoken` layers of external-secrets-operator (oci-external-secrets-operator v1.13.0 or later). The module writes `central_accesstoken_kv_uri` to the dis-system Key Vault as `external-secrets-operator-central-accesstoken-kv-url`; `multitenancy/secrets` copies it into the `external-secrets-operator-vars` Secret, which `multitenancy/central-accesstoken` reads through `postBuild.substituteFrom`. The layers run in the order `multitenancy` → `post-deploy` → `secrets` → `central-accesstoken`.

`central-accesstoken` creates the `ApplicationIdentity` `platform-system/central-accesstoken-eso` and the `ClusterSecretStore` `central-accesstoken-store`, usable only from namespaces labeled `accesstoken.dis.altinn.cloud/enabled: "true"`. The store reports NotReady until the managed identity dis-identity-operator creates for `central-accesstoken-eso` has Key Vault Secrets User on the token secret. Grant it on that secret only, not on the shared vault.

Disabling the flag removes the kustomizations and the `external-secrets-operator-central-accesstoken-kv-url` Key Vault secret, but leaves the identity, the store and the `platform-system/external-secrets-operator-vars` ExternalSecret from `multitenancy/secrets` in the cluster: all three are annotated `kustomize.toolkit.fluxcd.io/prune: disabled`, and removing them is a manual step. The ExternalSecret uses the default `deletionPolicy: Retain`, so after the Key Vault secret is gone it keeps the `external-secrets-operator-vars` Secret and reports `SecretSyncedError` until it is deleted.

## Flux dispatch tokens

Add entries to `flux_dispatch_tokens` to give product namespaces GitHub tokens for Flux `githubdispatch` Providers ([RFC 0019](https://github.com/Altinn/altinn-platform/blob/main/rfcs/0019-flux-workflow-notifications.md)). Each token works for one repository only. Set `flux_dispatch_github_app_id` and `flux_dispatch_github_app_installation_id` to the shared GitHub App. They need the external-secrets-operator release with the `multitenancy/flux-dispatch-*` layers (dis-way/gitops-manifests#2424) in the `flux_release_tag` ring.

The module writes the two IDs and each entry's values to the dis-system Key Vault. It does not write the App private key: pass the key from an ephemeral variable to the `ephemeral_secrets` input of the `dis_system_kv` module as `flux-dispatch-github-app-private-key`, and list the name in `ephemeral_secret_names`. This keeps the key out of Terraform state and saved plans. Until the key is in the vault, the kustomizations apply but no token is generated.

The first entry adds the `flux-dispatch-app` kustomization to `external-secrets-operator`. Each entry gets its own flux configuration `flux-dispatch-<name>`, with `secrets` before `token`, created after `external-secrets-operator`. AKS limits kustomization names, so `<name>` is at most 15 characters.

Upgrading from a306ff8 or earlier recreates each existing entry's token objects once, so its destination Secret is missing for a few minutes.

Add the repository to the App installation together with its entry, and remove it when the entry goes. Removing an entry deletes its token objects, including the destination Secret, and its Key Vault secrets. It leaves the `platform-system/flux-dispatch-<name>-vars` ExternalSecret, which is annotated `kustomize.toolkit.fluxcd.io/prune: disabled`; delete it by hand. Removing the last entry also leaves the `platform-system/flux-dispatch-github-app` ExternalSecret and its Secret, which holds the private key.

Each entry needs its own Secret, so two entries cannot share a `token_namespace` and `token_secret_name`. Do not change an entry's `github_repository_name` and `token_namespace` at the same time: the token is renewed for the new repository only at the next refresh, up to 30 minutes later, and until then the new namespace gets a token for the old repository. Add an entry with a new name instead, then remove the old one.

## DIS Blob operator

Set `enable_dis_blob_operator = true` to deploy dis-blob-operator ([RFC 0024](https://github.com/Altinn/altinn-platform/pull/4574)). It defaults to `false`. The operator creates storage accounts in `dis_resource_group_name` through Azure Service Operator (ASO), so it has no Azure identity of its own.

Before you enable it:

- Apply the ASO changes for `storage.azure.com` in the `dis_azure_service_operator_*` module of the cluster: the CRD pattern and the permissions. If the cluster sets `dis_blob_vpn_exit_node_subnet_id`, also add that subnet to `aso_service_endpoint_subnet_ids` of that module.
- Give the GUID of the custom blob writer role of that module to `dis_blob_writer_role_definition_id`. If the ASO module depends on this module, its output causes a dependency cycle. Then give one fixed GUID to `dis_blob_writer_role_definition_id` of both modules.
- Release the `dis-blob` package to the `flux_release_tag` ring. The release must have the `multitenancy/secrets` layer.
- Enable the `Microsoft.Storage` service endpoint on the subnets in `dis_blob_aks_subnet_ids` and `dis_blob_vpn_exit_node_subnet_id`. Use the region of these subnets for `dis_blob_location`: the endpoint is for storage accounts in the same region.

`dis_blob_default_redundancy` and `dis_blob_max_accounts_per_namespace` are optional. When they are empty, the operator uses its built-in defaults.

The module writes the operator settings to the dis-system Key Vault as secrets named `dis-blob-<variable in kebab-case>`, for example `dis-blob-disblob-location`. It writes an optional setting only when it is set. The flux configuration `dis-blob` has two kustomizations:

1. `secrets` applies `./multitenancy/secrets/`. Its ExternalSecrets write the Secrets `dis-blob-vars` and `dis-blob-optional-vars` in `platform-system` from `dis-system-store`.
2. `dis-blob` applies `./multitenancy/` after `secrets`. The operator's Flux Kustomization reads both Secrets with `postBuild.substituteFrom`.

Terraform creates the configuration after the Key Vault secrets and after the `external-secrets-operator` configuration, which creates `dis-system-store`.

A changed setting reaches the operator after a maximum of approximately 65 minutes. The ExternalSecrets read the Key Vault every hour. Flux applies the new value in the next 5 minutes. The same delay applies when you remove an optional setting.

When you set `enable_dis_blob_operator` to `false` again, Terraform deletes the flux configuration and the Key Vault secrets. The operator, both ExternalSecrets and both Secrets stay in the cluster, because the kustomizations do not prune. The ExternalSecret `dis-blob-vars` then reports a sync error. Delete these objects by hand.
