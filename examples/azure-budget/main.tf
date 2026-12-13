# A monthly budget of 20 (in the billing currency) on an existing resource group, with the default
# alerts. The sandbox has no cost or budget access, so run `terraform plan` there; apply it in a
# real subscription. Set ARM_SUBSCRIPTION_ID (and sign in with `az login`) before running.
# Callers outside this repo pin a release tag instead of the local path:
#   source = "git::https://github.com/finchtechnology/terraform-modules-aws-azure.git//modules/azure/budget?ref=azure-budget-v0.1.0"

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
  description = "Existing resource group the budget covers."
  type        = string
}

module "budget" {
  source = "../../modules/azure/budget"

  name                = "finch-example-monthly"
  resource_group_name = var.resource_group_name
  amount              = 20
  alert_emails        = ["contact@finchtechsolutions.com"]
}

output "alerts" {
  description = "Alerts the budget sends."
  value       = module.budget.alerts
}
