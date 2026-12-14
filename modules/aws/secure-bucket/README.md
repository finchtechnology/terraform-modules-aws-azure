# aws/secure-bucket

An S3 bucket with the safe settings on from the start: all four public access block settings, ACLs disabled (bucket owner enforced), versioning, default encryption (SSE-S3, or SSE-KMS with a Bucket Key when you pass a key), a bucket policy that refuses plain HTTP and TLS older than 1.2, a lifecycle rule that expires old versions and cleans up failed multipart uploads, optional server access logging, and required tags.

## Usage

```hcl
module "bucket" {
  source = "git::https://github.com/finchtechnology/terraform-modules-aws-azure.git//modules/aws/secure-bucket?ref=aws-secure-bucket-v1.0.0"

  bucket_name = "finch-demo-artifacts"

  tags = {
    environment = "sandbox"
    managed_by  = "Terraform"
  }
}
```

A runnable example is in [examples/aws-secure-bucket](../../../examples/aws-secure-bucket).

Pin a release tag. From `aws-secure-bucket-v1.0.0` the module follows semantic versioning: a change that breaks existing callers (a renamed or removed input or output, or a change that replaces resources) bumps the major version, and the [changelog](CHANGELOG.md) says what changed.

## Design notes

- `tags` must include every key in `required_tag_keys` (default `environment` and `managed_by`), so an untagged bucket fails at plan time instead of in a cost report.
- Versioning can't be turned off. `noncurrent_version_expiration_days` (default 90) keeps replaced and deleted versions from growing the bill.
- SSE-S3 is the default so the module works without a KMS key. With `kms_key_arn`, the caller grants the key to whoever reads and writes the bucket.
- `force_destroy` defaults to false; set it only in short-lived sandboxes and tests.
- The provider is configured by the caller; this module has no provider block.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| terraform | >= 1.17 |
| aws | ~> 6.0 |

## Providers

| Name | Version |
|------|---------|
| aws | ~> 6.0 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [aws_s3_bucket.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket) | resource |
| [aws_s3_bucket_lifecycle_configuration.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_lifecycle_configuration) | resource |
| [aws_s3_bucket_logging.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_logging) | resource |
| [aws_s3_bucket_ownership_controls.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_ownership_controls) | resource |
| [aws_s3_bucket_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_policy) | resource |
| [aws_s3_bucket_public_access_block.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_public_access_block) | resource |
| [aws_s3_bucket_server_side_encryption_configuration.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_server_side_encryption_configuration) | resource |
| [aws_s3_bucket_versioning.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_versioning) | resource |
| [aws_iam_policy_document.tls_only](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| access\_log\_bucket | Name of an existing bucket to receive server access logs. Null turns access logging off. | `string` | `null` | no |
| access\_log\_prefix | Key prefix for access logs in access\_log\_bucket. Defaults to `<bucket_name>/`. | `string` | `null` | no |
| bucket\_name | Globally unique bucket name. 3 to 63 lowercase letters, digits, dots or hyphens. Finch examples start it with `finch-`. | `string` | n/a | yes |
| force\_destroy | Let terraform destroy delete a bucket that still holds objects. Leave false outside short-lived sandboxes and tests. | `bool` | `false` | no |
| kms\_key\_arn | KMS key ARN for SSE-KMS (with an S3 Bucket Key to cut KMS requests). Null uses SSE-S3 (AES-256). | `string` | `null` | no |
| noncurrent\_version\_expiration\_days | Days to keep an object version after it is replaced or deleted. Versioning is always on; this keeps old versions from piling up. | `number` | `90` | no |
| required\_tag\_keys | Tag keys that tags must include. | `list(string)` | <pre>[<br/>  "environment",<br/>  "managed_by"<br/>]</pre> | no |
| tags | Tags for every resource that supports them. Must include every key in required\_tag\_keys. | `map(string)` | n/a | yes |

## Outputs

| Name | Description |
|------|-------------|
| bucket\_arn | Bucket ARN. |
| bucket\_id | Bucket name. |
| bucket\_regional\_domain\_name | Regional domain name of the bucket. |
| encryption | Server-side encryption in use: `AES256` (SSE-S3) or `aws:kms`. |
<!-- END_TF_DOCS -->
