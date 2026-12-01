terraform {
  required_version = ">= 1.2.0" # lifecycle replace_triggered_by
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 5.0.0"
    }
  }
}
