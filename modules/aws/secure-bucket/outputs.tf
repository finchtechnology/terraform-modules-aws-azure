output "bucket_id" {
  description = "Bucket name."
  value       = aws_s3_bucket.this.id
}

output "bucket_arn" {
  description = "Bucket ARN."
  value       = aws_s3_bucket.this.arn
}

output "bucket_regional_domain_name" {
  description = "Regional domain name of the bucket."
  value       = aws_s3_bucket.this.bucket_regional_domain_name
}

output "encryption" {
  description = "Server-side encryption in use: `AES256` (SSE-S3) or `aws:kms`."
  value       = var.kms_key_arn == null ? "AES256" : "aws:kms"
}
