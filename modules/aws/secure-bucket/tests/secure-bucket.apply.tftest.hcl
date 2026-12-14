# Apply-mode test: deploys the module in a live AWS sandbox, checks what AWS returned, then
# destroys everything. Needs AWS credentials (the sandbox apply role in CI). Run with
#   scripts/apply-tests.sh aws
# Mocked tests in secure-bucket.mock.tftest.hcl run on every PR without credentials.

provider "aws" {
  region = "us-east-1"
}

variables {
  tags          = { environment = "test", managed_by = "Terraform", test = "apply" }
  force_destroy = true
}

run "setup" {
  module {
    source = "./tests/setup"
  }
}

run "deploy_defaults" {
  command = apply

  variables {
    bucket_name = run.setup.bucket_name
  }

  assert {
    condition     = output.bucket_id == run.setup.bucket_name && output.bucket_arn == "arn:aws:s3:::${run.setup.bucket_name}"
    error_message = "The bucket should exist with the requested name."
  }

  assert {
    condition = alltrue([
      aws_s3_bucket_public_access_block.this.block_public_acls,
      aws_s3_bucket_public_access_block.this.block_public_policy,
      aws_s3_bucket_public_access_block.this.ignore_public_acls,
      aws_s3_bucket_public_access_block.this.restrict_public_buckets,
    ])
    error_message = "All four public access block settings should be on in AWS."
  }

  assert {
    condition     = aws_s3_bucket_versioning.this.versioning_configuration[0].status == "Enabled"
    error_message = "Versioning should be on in AWS."
  }

  assert {
    condition     = one([for r in aws_s3_bucket_server_side_encryption_configuration.this.rule : one(r.apply_server_side_encryption_by_default).sse_algorithm]) == "AES256"
    error_message = "Default encryption should be SSE-S3 in AWS."
  }

  assert {
    condition     = toset([for s in jsondecode(aws_s3_bucket_policy.this.policy).Statement : s.Sid]) == toset(["DenyInsecureTransport", "DenyOldTls"])
    error_message = "The stored bucket policy should hold both TLS statements."
  }

  assert {
    condition     = aws_s3_bucket.this.tags["test"] == "apply"
    error_message = "Tags should reach the bucket."
  }
}
