terraform {
  required_version = ">= 1.3" # endswith (1.3), lifecycle replace_triggered_by (1.2)
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 5.0.0"
    }
  }
}
