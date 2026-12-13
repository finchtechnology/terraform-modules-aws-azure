# Deploys azure/secure-storage with one private container into an existing resource group, such as
# the sandbox's one resource group. Set ARM_SUBSCRIPTION_ID (and sign in with `az login`) before
# running. The account name is derived from the resource group ID so it is unique and stable.
# Callers outside this repo pin a release tag instead of the local path:
#   source = "git::https://github.com/finchtechnology/terraform-modules-aws-azure.git//modules/azure/secure-storage?ref=azure-secure-storage-v0.1.0"

terraform {
  required_version = ">= 1.17"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
  }
}

provider "azurerm" {
  features {}

  # The sandbox identity can't register resource providers.
  resource_provider_registrations = "none"

  # Account keys are off, so Terraform signs in to storage with Entra ID.
  storage_use_azuread = true
}

variable "resource_group_name" {
  description = "Existing resource group to deploy into (the sandbox provides one)."
  type        = string
}

data "azurerm_resource_group" "this" {
  name = var.resource_group_name
}

module "storage" {
  source = "../../modules/azure/secure-storage"

  storage_account_name = "finchex${substr(sha1(data.azurerm_resource_group.this.id), 0, 12)}"
  resource_group_name  = var.resource_group_name
  containers           = ["reports"]

  tags = {
    environment = "sandbox"
    managed_by  = "Terraform"
    project     = "terraform-modules-aws-azure"
  }
}

output "storage_account_name" {
  description = "Name of the example storage account."
  value       = module.storage.storage_account_name
}

output "public_network_access_enabled" {
  description = "False: the example account has no public endpoint."
  value       = module.storage.public_network_access_enabled
}
