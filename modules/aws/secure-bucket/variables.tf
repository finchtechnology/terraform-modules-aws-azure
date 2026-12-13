variable "bucket_name" {
  description = "Globally unique bucket name. 3 to 63 lowercase letters, digits, dots or hyphens. Finch examples start it with `finch-`."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.bucket_name)) && !strcontains(var.bucket_name, "..") && !can(regex("^\\d+\\.\\d+\\.\\d+\\.\\d+$", var.bucket_name))
    error_message = "bucket_name must be 3 to 63 lowercase letters, digits, dots or hyphens, start and end with a letter or digit, and not look like an IP address."
  }
}

variable "kms_key_arn" {
  description = "KMS key ARN for SSE-KMS (with an S3 Bucket Key to cut KMS requests). Null uses SSE-S3 (AES-256)."
  type        = string
  default     = null

  validation {
    condition     = var.kms_key_arn == null || can(regex("^arn:aws[a-z-]*:kms:[a-z0-9-]+:\\d{12}:(key|alias)/.+$", var.kms_key_arn))
    error_message = "kms_key_arn must be a KMS key or alias ARN."
  }
}

variable "noncurrent_version_expiration_days" {
  description = "Days to keep an object version after it is replaced or deleted. Versioning is always on; this keeps old versions from piling up."
  type        = number
  default     = 90

  validation {
    condition     = var.noncurrent_version_expiration_days >= 1
    error_message = "noncurrent_version_expiration_days must be at least 1."
  }
}

variable "access_log_bucket" {
  description = "Name of an existing bucket to receive server access logs. Null turns access logging off."
  type        = string
  default     = null
}

variable "access_log_prefix" {
  description = "Key prefix for access logs in access_log_bucket. Defaults to `<bucket_name>/`."
  type        = string
  default     = null
}

variable "force_destroy" {
  description = "Let terraform destroy delete a bucket that still holds objects. Leave false outside short-lived sandboxes and tests."
  type        = bool
  default     = false
}

variable "required_tag_keys" {
  description = "Tag keys that tags must include."
  type        = list(string)
  default     = ["environment", "managed_by"]
}

variable "tags" {
  description = "Tags for every resource that supports them. Must include every key in required_tag_keys."
  type        = map(string)

  validation {
    condition     = alltrue([for k in var.required_tag_keys : contains(keys(var.tags), k)])
    error_message = "tags must include every key in required_tag_keys."
  }
}
