data "azurerm_resource_group" "this" {
  name = var.resource_group_name
}

locals {
  location = coalesce(var.location, data.azurerm_resource_group.this.location)

  # With nothing on the allow lists, the account has no public endpoint at all.
  public_network_access_enabled = length(var.allowed_ip_ranges) + length(var.allowed_subnet_ids) > 0
}

# prevent_destroy can't come from a variable, and sandbox accounts must be destroyable. Soft delete
# and versioning protect the data; callers that need more add a delete lock.
# tflint-ignore: azurerm_resources_missing_prevent_destroy
resource "azurerm_storage_account" "this" {
  #checkov:skip=CKV2_AZURE_1:Microsoft-managed keys plus infrastructure encryption by default; a customer-managed key needs a Key Vault the caller owns.
  #checkov:skip=CKV2_AZURE_33:Private endpoints need DNS zones and a VNet design per caller; public access is off unless an allow list is set.
  #checkov:skip=CKV_AZURE_59:Public network access is Disabled unless allowed_ip_ranges or allowed_subnet_ids is set, and the firewall still denies by default.
  #checkov:skip=CKV_AZURE_33:Queue logging applies to queues, which this module doesn't create.
  #checkov:skip=CKV_AZURE_206:LRS is the default to keep cost low; replication_type takes ZRS, GRS or GZRS.
  name                = var.storage_account_name
  resource_group_name = var.resource_group_name
  location            = local.location

  account_kind             = "StorageV2"
  account_tier             = "Standard"
  account_replication_type = var.replication_type
  access_tier              = "Hot"

  min_tls_version                   = "TLS1_2"
  https_traffic_only_enabled        = true
  infrastructure_encryption_enabled = true
  allow_nested_items_to_be_public   = false
  public_network_access             = local.public_network_access_enabled ? "Enabled" : "Disabled"
  shared_access_key_enabled         = var.shared_access_key_enabled
  default_to_oauth_authentication   = true
  cross_tenant_replication_enabled  = false
  local_user_enabled                = false
  sftp_enabled                      = false

  network_rules {
    default_action             = "Deny"
    bypass                     = ["AzureServices"]
    ip_rules                   = var.allowed_ip_ranges
    virtual_network_subnet_ids = var.allowed_subnet_ids
  }

  blob_properties {
    versioning_enabled = true

    delete_retention_policy {
      days = var.blob_soft_delete_days
    }

    container_delete_retention_policy {
      days = var.blob_soft_delete_days
    }
  }

  dynamic "sas_policy" {
    for_each = var.shared_access_key_enabled ? [1] : []

    content {
      expiration_period = "0.01:00:00"
      expiration_action = "Log"
    }
  }

  tags = var.tags
}

resource "azurerm_storage_container" "this" {
  #checkov:skip=CKV2_AZURE_21:Blob read logging needs a diagnostic setting and a Log Analytics workspace the caller owns.
  for_each = var.containers

  name                  = each.value
  storage_account_id    = azurerm_storage_account.this.id
  container_access_type = "private"
}
