# Deploys aws/network with its defaults: 2 zones, no NAT gateway, flow logs to CloudWatch Logs.
# Callers outside this repo pin a release tag instead of the local path:
#   source = "git::https://github.com/finchtechnology/terraform-modules-aws-azure.git//modules/aws/network?ref=aws-network-v0.1.0"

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
  region = var.region

  default_tags {
    tags = {
      environment = "sandbox"
      managed_by  = "Terraform"
      project     = "terraform-modules-aws-azure"
    }
  }
}

variable "region" {
  description = "AWS region (the sandbox allows us-east-1 and us-west-2)."
  type        = string
  default     = "us-east-1"
}

module "network" {
  source = "../../modules/aws/network"

  name = "finch-example"
}

output "vpc_id" {
  description = "ID of the example VPC."
  value       = module.network.vpc_id
}

output "public_subnet_ids" {
  description = "Public subnet IDs."
  value       = module.network.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private subnet IDs."
  value       = module.network.private_subnet_ids
}
