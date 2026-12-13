# A $20 monthly budget with the default alerts (actual at 80% and 100%, forecast at 100%).
# The sandbox has no Budgets, so run `terraform plan` there; apply it in a real account.
# Callers outside this repo pin a release tag instead of the local path:
#   source = "git::https://github.com/finchtechnology/terraform-modules-aws-azure.git//modules/aws/budget?ref=aws-budget-v0.1.0"

terraform {
  required_version = ">= 1.17"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

module "budget" {
  source = "../../modules/aws/budget"

  name         = "finch-example-monthly"
  limit_amount = 20
  alert_emails = ["contact@finchtechsolutions.com"]

  tags = {
    environment = "sandbox"
    managed_by  = "Terraform"
    project     = "terraform-modules-aws-azure"
  }
}

output "budget_name" {
  description = "Name of the example budget."
  value       = module.budget.budget_name
}

output "alerts" {
  description = "Alerts the budget sends."
  value       = module.budget.alerts
}
