# Example: aws/secure-bucket

Deploys the secure bucket module with its defaults: SSE-S3 encryption, versioning, a TLS-only bucket policy and the lifecycle rule. The bucket is named `finch-example-<account ID>` so it is unique, and `force_destroy` is on so `terraform destroy` works even after you upload test objects.

```bash
cd examples/aws-secure-bucket
terraform init
terraform apply
terraform destroy
```

Cost: an empty bucket is free. Storage, requests and data transfer are billed as used, which is a fraction of a cent for a few test objects.
