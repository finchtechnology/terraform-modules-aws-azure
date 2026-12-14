# Helper for the apply-mode test: a bucket name that is unique to the sandbox account.
terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}

data "aws_caller_identity" "current" {}

output "bucket_name" {
  value = "finch-apply-test-${data.aws_caller_identity.current.account_id}"
}
