# Mocked tests: no Azure credentials needed. Run with
#   terraform test -filter=tests/secure-storage.mock.tftest.hcl

mock_provider "azurerm" {
  mock_data "azurerm_resource_group" {
    defaults = {
      location = "eastus"
    }
  }

  mock_resource "azurerm_storage_account" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Storage/storageAccounts/finchtest"
    }
  }
}

variables {
  storage_account_name = "finchtest"
  resource_group_name  = "rg-test"
  tags                 = { environment = "test", managed_by = "Terraform" }
}

run "defaults" {
  command = plan

  assert {
    condition     = azurerm_storage_account.this.public_network_access == "Disabled" && output.public_network_access_enabled == false
    error_message = "Public network access must be off when no allow list is set."
  }

  assert {
    condition     = azurerm_storage_account.this.allow_nested_items_to_be_public == false
    error_message = "Anonymous blob access must be off."
  }

  assert {
    condition     = azurerm_storage_account.this.shared_access_key_enabled == false && azurerm_storage_account.this.default_to_oauth_authentication == true
    error_message = "Access should be by Entra ID only by default."
  }

  assert {
    condition     = azurerm_storage_account.this.min_tls_version == "TLS1_2" && azurerm_storage_account.this.https_traffic_only_enabled
    error_message = "Only HTTPS with TLS 1.2 or later should be allowed."
  }

  assert {
    condition     = azurerm_storage_account.this.infrastructure_encryption_enabled
    error_message = "Infrastructure (double) encryption should be on."
  }

  assert {
    condition     = azurerm_storage_account.this.blob_properties[0].versioning_enabled && azurerm_storage_account.this.blob_properties[0].delete_retention_policy[0].days == 7
    error_message = "Blob versioning and 7-day soft delete should be on."
  }

  assert {
    condition     = azurerm_storage_account.this.network_rules[0].default_action == "Deny"
    error_message = "The storage firewall should deny by default."
  }

  assert {
    condition     = azurerm_storage_account.this.location == "eastus" && azurerm_storage_account.this.account_replication_type == "LRS"
    error_message = "Defaults should be the resource group's location and LRS."
  }

  assert {
    condition     = length(azurerm_storage_account.this.sas_policy) == 0 && length(azurerm_storage_container.this) == 0
    error_message = "No SAS policy without shared keys, and no containers unless asked."
  }
}

run "containers_are_private" {
  command = plan

  variables {
    containers = ["reports", "logs"]
  }

  assert {
    condition     = length(azurerm_storage_container.this) == 2 && alltrue([for c in azurerm_storage_container.this : c.container_access_type == "private"])
    error_message = "Every container should be private."
  }
}

run "allow_list_opens_firewall" {
  command = plan

  variables {
    allowed_ip_ranges  = ["203.0.113.0/24"]
    allowed_subnet_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/test-vnet/subnets/test-app"]
  }

  assert {
    condition     = azurerm_storage_account.this.public_network_access == "Enabled"
    error_message = "An allow list should turn on the public endpoint."
  }

  assert {
    condition     = azurerm_storage_account.this.network_rules[0].default_action == "Deny" && length(azurerm_storage_account.this.network_rules[0].ip_rules) == 1 && length(azurerm_storage_account.this.network_rules[0].virtual_network_subnet_ids) == 1
    error_message = "The firewall should still deny by default and allow only the listed IPs and subnets."
  }
}

run "shared_keys_get_sas_expiry" {
  command = plan

  variables {
    shared_access_key_enabled = true
  }

  assert {
    condition     = azurerm_storage_account.this.sas_policy[0].expiration_period == "0.01:00:00"
    error_message = "With shared keys on, SAS tokens should expire after an hour."
  }
}

run "missing_required_tag" {
  command = plan

  variables {
    tags = { managed_by = "Terraform" }
  }

  expect_failures = [var.tags]
}

run "invalid_names" {
  command = plan

  variables {
    storage_account_name = "Finch-Storage"
    containers           = ["Bad_Name"]
  }

  expect_failures = [var.storage_account_name, var.containers]
}

run "invalid_replication" {
  command = plan

  variables {
    replication_type = "PREMIUM"
  }

  expect_failures = [var.replication_type]
}
