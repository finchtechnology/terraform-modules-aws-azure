# Mocked tests: no AWS credentials needed. Run with
#   terraform test -filter=tests/secure-bucket.mock.tftest.hcl

mock_provider "aws" {
  mock_resource "aws_s3_bucket" {
    defaults = {
      arn = "arn:aws:s3:::finch-test-bucket"
      id  = "finch-test-bucket"
    }
  }

  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

variables {
  bucket_name = "finch-test-bucket"
  tags        = { environment = "test", managed_by = "Terraform" }
}

run "defaults" {
  command = plan

  assert {
    condition = alltrue([
      aws_s3_bucket_public_access_block.this.block_public_acls,
      aws_s3_bucket_public_access_block.this.block_public_policy,
      aws_s3_bucket_public_access_block.this.ignore_public_acls,
      aws_s3_bucket_public_access_block.this.restrict_public_buckets,
    ])
    error_message = "All four public access block settings must be on."
  }

  assert {
    condition     = aws_s3_bucket_versioning.this.versioning_configuration[0].status == "Enabled"
    error_message = "Versioning must be on."
  }

  assert {
    condition     = one([for r in aws_s3_bucket_server_side_encryption_configuration.this.rule : one(r.apply_server_side_encryption_by_default).sse_algorithm]) == "AES256"
    error_message = "Default encryption should be SSE-S3."
  }

  assert {
    condition     = aws_s3_bucket_ownership_controls.this.rule[0].object_ownership == "BucketOwnerEnforced"
    error_message = "ACLs must be disabled (BucketOwnerEnforced)."
  }

  assert {
    condition     = aws_s3_bucket.this.force_destroy == false
    error_message = "force_destroy must default to false."
  }

  assert {
    condition     = length(aws_s3_bucket_logging.this) == 0
    error_message = "Access logging should be off unless access_log_bucket is set."
  }

  assert {
    condition     = output.encryption == "AES256"
    error_message = "encryption output should report AES256."
  }
}

run "kms_encryption" {
  command = plan

  variables {
    kms_key_arn = "arn:aws:kms:us-east-1:000000000000:key/11111111-2222-3333-4444-555555555555"
  }

  assert {
    condition     = one([for r in aws_s3_bucket_server_side_encryption_configuration.this.rule : one(r.apply_server_side_encryption_by_default).sse_algorithm]) == "aws:kms"
    error_message = "kms_key_arn should switch encryption to SSE-KMS."
  }

  assert {
    condition     = one(aws_s3_bucket_server_side_encryption_configuration.this.rule).bucket_key_enabled == true
    error_message = "SSE-KMS should use an S3 Bucket Key."
  }
}

run "access_logging" {
  command = plan

  variables {
    access_log_bucket = "finch-test-logs"
  }

  assert {
    condition     = aws_s3_bucket_logging.this[0].target_bucket == "finch-test-logs" && aws_s3_bucket_logging.this[0].target_prefix == "finch-test-bucket/"
    error_message = "Access logs should go to access_log_bucket under <bucket_name>/."
  }
}

run "lifecycle" {
  command = plan

  variables {
    noncurrent_version_expiration_days = 30
  }

  assert {
    condition     = one(aws_s3_bucket_lifecycle_configuration.this.rule).noncurrent_version_expiration[0].noncurrent_days == 30
    error_message = "Old versions should expire after noncurrent_version_expiration_days."
  }

  assert {
    condition     = one(aws_s3_bucket_lifecycle_configuration.this.rule).abort_incomplete_multipart_upload[0].days_after_initiation == 7
    error_message = "Incomplete multipart uploads should be cleaned up after 7 days."
  }
}

run "tls_policy" {
  # Mocked apply, so the bucket ARN is known and the policy statements can be read back.
  command = apply

  assert {
    condition = toset([
      for st in data.aws_iam_policy_document.tls_only.statement : "${st.effect}:${one(st.condition).variable}"
    ]) == toset(["Deny:aws:SecureTransport", "Deny:s3:TlsVersion"])
    error_message = "The bucket policy should deny insecure transport and TLS older than 1.2."
  }

  assert {
    condition     = alltrue([for st in data.aws_iam_policy_document.tls_only.statement : contains(st.resources, "arn:aws:s3:::finch-test-bucket/*")])
    error_message = "The TLS statements should cover the bucket's objects."
  }
}

run "missing_required_tag" {
  command = plan

  variables {
    tags = { environment = "test" }
  }

  expect_failures = [var.tags]
}

run "invalid_bucket_name" {
  command = plan

  variables {
    bucket_name = "Finch_Bad"
  }

  expect_failures = [var.bucket_name]
}

run "invalid_kms_key" {
  command = plan

  variables {
    kms_key_arn = "not-an-arn"
  }

  expect_failures = [var.kms_key_arn]
}
