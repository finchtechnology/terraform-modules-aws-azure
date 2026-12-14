# Helper for the apply-mode test: a storage account name that is unique to the sandbox's resource
# group and stable within it.
terraform {
  required_providers {
    azurerm = {
      source = "hashicorp/azurerm"
    }
  }
}

variable "resource_group_name" {
  type = string
}

data "azurerm_resource_group" "this" {
  name = var.resource_group_name
}

output "storage_account_name" {
  value = "finchat${substr(sha1(data.azurerm_resource_group.this.id), 0, 12)}"
}
