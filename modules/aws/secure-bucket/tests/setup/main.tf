# Helper for the apply-mode test: a bucket name with a random suffix, so it is globally unique.
# Account IDs never go in resource names.
terraform {
  required_providers {
    random = {
      source = "hashicorp/random"
    }
  }
}

resource "random_id" "suffix" {
  byte_length = 4
}

output "bucket_name" {
  value = "finch-apply-test-${random_id.suffix.hex}"
}
