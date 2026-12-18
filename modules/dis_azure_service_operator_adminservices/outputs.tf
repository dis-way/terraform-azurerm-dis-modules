output "azurerm_user_assigned_identity_principal_id" {
  description = "The principal ID of the Azure Service Operator User Assigned Managed Identity."
  value       = azurerm_user_assigned_identity.aso_identity.principal_id
}

output "dis_blob_writer_role_definition_id" {
  description = "The GUID of the custom blob writer role. dis-blob reads it as DISBLOB_WRITER_ROLE_DEFINITION_ID."
  value       = azurerm_role_definition.dis_blob_writer.role_definition_id
}
