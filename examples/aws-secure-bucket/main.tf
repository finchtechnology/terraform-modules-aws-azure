# Deploys aws/secure-bucket with its defaults: SSE-S3, versioning, TLS-only policy, no access logs.
# The bucket name ends with the account ID so it is unique, and force_destroy is on because the
# sandbox is deleted after 4 hours.
# Callers outside this repo pin a release tag instead of the local path:
#   source = "git::https://github.com/finchtechnology/terraform-modules-aws-azure.git//modules/aws/secure-bucket?ref=aws-secure-bucket-v0.1.0"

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
}

variable "region" {
  description = "AWS region (the sandbox allows us-east-1 and us-west-2)."
  type        = string
  default     = "us-east-1"
}

data "aws_caller_identity" "current" {}

module "bucket" {
  source = "../../modules/aws/secure-bucket"

  bucket_name   = "finch-example-${data.aws_caller_identity.current.account_id}"
  force_destroy = true

  tags = {
    environment = "sandbox"
    managed_by  = "Terraform"
    project     = "terraform-modules-aws-azure"
  }
}

output "bucket_id" {
  description = "Name of the example bucket."
  value       = module.bucket.bucket_id
}

output "bucket_arn" {
  description = "ARN of the example bucket."
  value       = module.bucket.bucket_arn
}
