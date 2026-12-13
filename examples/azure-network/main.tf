# Deploys azure/network with its defaults (app and data subnets, no NAT gateway) into an existing
# resource group, such as the sandbox's one resource group. Set ARM_SUBSCRIPTION_ID (and sign in
# with `az login`) before running.
# Callers outside this repo pin a release tag instead of the local path:
#   source = "git::https://github.com/finchtechnology/terraform-modules-aws-azure.git//modules/azure/network?ref=azure-network-v0.1.0"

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
}

variable "resource_group_name" {
  description = "Existing resource group to deploy into (the sandbox provides one)."
  type        = string
}

module "network" {
  source = "../../modules/azure/network"

  name                = "finch-example"
  resource_group_name = var.resource_group_name

  tags = {
    environment = "sandbox"
    managed_by  = "Terraform"
    project     = "terraform-modules-aws-azure"
  }
}

output "vnet_id" {
  description = "ID of the example virtual network."
  value       = module.network.vnet_id
}

output "subnet_ids" {
  description = "Subnet IDs, keyed by subnet key."
  value       = module.network.subnet_ids
}
