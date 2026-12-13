variable "storage_account_name" {
  description = "Globally unique storage account name: 3 to 24 lowercase letters and digits."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.storage_account_name))
    error_message = "storage_account_name must be 3 to 24 lowercase letters and digits."
  }
}

variable "resource_group_name" {
  description = "Name of an existing resource group to deploy into. This module never creates a resource group."
  type        = string
}

variable "location" {
  description = "Azure region (for example `eastus`). Null uses the resource group's location."
  type        = string
  default     = null
}

variable "replication_type" {
  description = "Replication: LRS (cheapest, one datacenter), ZRS, GRS, RAGRS, GZRS or RAGZRS."
  type        = string
  default     = "LRS"

  validation {
    condition     = contains(["LRS", "ZRS", "GRS", "RAGRS", "GZRS", "RAGZRS"], var.replication_type)
    error_message = "replication_type must be one of LRS, ZRS, GRS, RAGRS, GZRS or RAGZRS."
  }
}

variable "containers" {
  description = "Private blob containers to create."
  type        = set(string)
  default     = []

  validation {
    condition     = alltrue([for c in var.containers : can(regex("^[a-z0-9](?:[a-z0-9]|-[a-z0-9]){2,62}$", c))])
    error_message = "Container names must be 3 to 63 lowercase letters, digits or single hyphens, starting and ending with a letter or digit."
  }
}

variable "allowed_ip_ranges" {
  description = "Public IPs or CIDR ranges (for example your office) allowed through the storage firewall. With this and allowed_subnet_ids both empty, public network access is off."
  type        = list(string)
  default     = []
}

variable "allowed_subnet_ids" {
  description = "Subnet IDs allowed through the storage firewall. Each subnet needs the Microsoft.Storage service endpoint (azure/network: service_endpoints = [\"Microsoft.Storage\"])."
  type        = list(string)
  default     = []
}

variable "shared_access_key_enabled" {
  description = "Allow access with account keys and SAS tokens. Off by default, so access is by Microsoft Entra ID only. When on, SAS tokens expire after an hour."
  type        = bool
  default     = false
}

variable "blob_soft_delete_days" {
  description = "Days a deleted blob, and a deleted container, can be restored."
  type        = number
  default     = 7

  validation {
    condition     = var.blob_soft_delete_days >= 1 && var.blob_soft_delete_days <= 365
    error_message = "blob_soft_delete_days must be between 1 and 365."
  }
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
