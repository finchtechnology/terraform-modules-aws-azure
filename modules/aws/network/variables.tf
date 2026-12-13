variable "name" {
  description = "Name prefix for every resource (for example `demo`). Lowercase letters, digits and hyphens."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,30}[a-z0-9]$", var.name))
    error_message = "name must be 3 to 32 lowercase letters, digits or hyphens, and not start or end with a hyphen."
  }
}

variable "cidr_block" {
  description = "IPv4 CIDR block for the VPC."
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.cidr_block, 0)) && tonumber(split("/", var.cidr_block)[1]) <= 24
    error_message = "cidr_block must be a valid IPv4 CIDR block of /24 or larger."
  }
}

variable "az_count" {
  description = "Number of availability zones to spread subnets across when availability_zones is null. Each zone gets one public and one private subnet."
  type        = number
  default     = 2

  validation {
    condition     = var.az_count >= 2 && var.az_count <= 3
    error_message = "az_count must be 2 or 3."
  }
}

variable "availability_zones" {
  description = "Zones to use, in order (for example `[\"us-east-1a\", \"us-east-1b\"]`). Null takes the first az_count zones the region offers."
  type        = list(string)
  default     = null

  validation {
    condition     = var.availability_zones == null || try(length(var.availability_zones) >= 2 && length(var.availability_zones) <= 3, false)
    error_message = "availability_zones must list 2 or 3 zones."
  }
}

variable "subnet_newbits" {
  description = "Bits added to the VPC prefix for each subnet (8 turns a /16 into /24 subnets)."
  type        = number
  default     = 8

  validation {
    condition     = var.subnet_newbits >= 2 && var.subnet_newbits <= 12
    error_message = "subnet_newbits must be between 2 and 12."
  }
}

variable "enable_nat_gateway" {
  description = "Create one NAT gateway (in the first public subnet) so private subnets can reach the internet. Off by default because NAT gateways bill hourly."
  type        = bool
  default     = false
}

variable "enable_flow_logs" {
  description = "Capture VPC flow logs."
  type        = bool
  default     = true
}

variable "flow_log_destination_type" {
  description = "Where flow logs go: `cloud-watch-logs` (a log group this module creates) or `s3` (an existing bucket)."
  type        = string
  default     = "cloud-watch-logs"

  validation {
    condition     = contains(["cloud-watch-logs", "s3"], var.flow_log_destination_type)
    error_message = "flow_log_destination_type must be cloud-watch-logs or s3."
  }
}

variable "flow_log_s3_bucket_arn" {
  description = "ARN of an existing S3 bucket for flow logs. Required when flow_log_destination_type is `s3`."
  type        = string
  default     = null
}

variable "flow_log_retention_days" {
  description = "Days to keep flow logs in CloudWatch Logs."
  type        = number
  default     = 7

  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653], var.flow_log_retention_days)
    error_message = "flow_log_retention_days must be a retention period CloudWatch Logs supports (1, 3, 5, 7, 14, 30, 60, 90, ... 3653)."
  }
}

variable "flow_log_kms_key_arn" {
  description = "KMS key ARN to encrypt the flow log group. Null uses CloudWatch Logs' default encryption."
  type        = string
  default     = null
}

variable "flow_log_traffic_type" {
  description = "Traffic to log: ACCEPT, REJECT or ALL."
  type        = string
  default     = "ALL"

  validation {
    condition     = contains(["ACCEPT", "REJECT", "ALL"], var.flow_log_traffic_type)
    error_message = "flow_log_traffic_type must be ACCEPT, REJECT or ALL."
  }
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
