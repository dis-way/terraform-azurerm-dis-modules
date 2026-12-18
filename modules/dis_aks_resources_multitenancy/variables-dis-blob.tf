variable "enable_dis_blob_operator" {
  type        = bool
  default     = false
  description = "Enable the dis-blob operator in the cluster."
}

variable "dis_blob_location" {
  type        = string
  description = "Azure location for the storage accounts of DIS Blob."
  default     = ""
  validation {
    condition     = var.enable_dis_blob_operator == false || (var.enable_dis_blob_operator == true && length(var.dis_blob_location) > 0)
    error_message = "You must provide a value for dis_blob_location when enable_dis_blob_operator is true."
  }
}

variable "dis_blob_environment" {
  type        = string
  description = "Environment name passed to DIS Blob. It is part of the generated storage account names."
  default     = ""
  validation {
    condition     = var.enable_dis_blob_operator == false || (var.enable_dis_blob_operator == true && length(var.dis_blob_environment) > 0)
    error_message = "You must provide a value for dis_blob_environment when enable_dis_blob_operator is true."
  }
}

variable "dis_blob_aks_subnet_ids" {
  type        = string
  description = "AKS subnet IDs that the storage account firewall of DIS Blob allows, as one comma-separated string."
  default     = ""
  validation {
    condition     = var.enable_dis_blob_operator == false || (var.enable_dis_blob_operator == true && length(var.dis_blob_aks_subnet_ids) > 0)
    error_message = "You must provide a value for dis_blob_aks_subnet_ids when enable_dis_blob_operator is true."
  }
}

variable "dis_blob_writer_role_definition_id" {
  type        = string
  description = "GUID of the custom blob writer role, in lower case. The dis_azure_service_operator modules create the role and give its GUID in the output dis_blob_writer_role_definition_id. The operator grants this role for role: writer on a container."
  default     = ""
  validation {
    condition     = var.enable_dis_blob_operator == false || (var.enable_dis_blob_operator == true && length(var.dis_blob_writer_role_definition_id) > 0)
    error_message = "You must provide a value for dis_blob_writer_role_definition_id when enable_dis_blob_operator is true."
  }
  validation {
    condition     = var.dis_blob_writer_role_definition_id == "" || can(regex("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", var.dis_blob_writer_role_definition_id))
    error_message = "dis_blob_writer_role_definition_id must be empty or a GUID in lower case. Give the GUID, not the resource ID of the role."
  }
}

variable "enable_dis_blob_vpn_exit_node_subnet" {
  type        = bool
  default     = false
  description = "Set to true when dis_blob_vpn_exit_node_subnet_id is provided. A plan-time flag, so the same apply can create the subnet. It decides if DISBLOB_VPN_EXIT_NODE_SUBNET_ID is written to the dis-system Key Vault."
}

variable "dis_blob_vpn_exit_node_subnet_id" {
  type        = string
  description = "Optional VPN exit node subnet ID that the storage account firewall of DIS Blob allows. Requires enable_dis_blob_vpn_exit_node_subnet = true."
  default     = ""
  validation {
    condition     = var.enable_dis_blob_vpn_exit_node_subnet == (length(var.dis_blob_vpn_exit_node_subnet_id) > 0)
    error_message = "Set enable_dis_blob_vpn_exit_node_subnet = true exactly when dis_blob_vpn_exit_node_subnet_id is non-empty."
  }
}

variable "dis_blob_default_redundancy" {
  type        = string
  description = "Optional default redundancy of the DIS Blob storage accounts: LRS, ZRS, GRS or GZRS. Empty means that the operator uses its built-in default. Use a literal value, because it decides at plan time if the value is written to the dis-system Key Vault."
  default     = ""
  validation {
    condition     = contains(["", "LRS", "ZRS", "GRS", "GZRS"], var.dis_blob_default_redundancy)
    error_message = "dis_blob_default_redundancy must be empty or one of LRS, ZRS, GRS, GZRS."
  }
}

variable "dis_blob_max_accounts_per_namespace" {
  type        = string
  description = "Optional maximum number of DIS Blob StorageAccount objects in one product namespace. Empty means that the operator uses its built-in default. Use a literal value, because it decides at plan time if the value is written to the dis-system Key Vault."
  default     = ""
  validation {
    condition     = var.dis_blob_max_accounts_per_namespace == "" || can(regex("^[1-9][0-9]*$", var.dis_blob_max_accounts_per_namespace))
    error_message = "dis_blob_max_accounts_per_namespace must be empty or a positive whole number."
  }
}
