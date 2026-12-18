terraform {
  # Terraform 1.8 is the first version with provider-defined functions,
  # for example provider::azurerm::parse_resource_id.
  required_version = ">= 1.8.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 5.0.0"
    }
  }
}
