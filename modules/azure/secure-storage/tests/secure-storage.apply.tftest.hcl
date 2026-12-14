# Apply-mode test: deploys the module into the live Azure sandbox's resource group, checks what
# Azure returned, then destroys everything. Run locally (the sandbox's GitHub identity can't be
# granted roles) after `az login`, with ARM_SUBSCRIPTION_ID and TF_VAR_resource_group_name set:
#   scripts/apply-tests.sh azure
# Mocked tests in secure-storage.mock.tftest.hcl run on every PR without credentials.

provider "azurerm" {
  features {}

  # The sandbox identity can't register resource providers.
  resource_provider_registrations = "none"

  # Account keys are off, so Terraform signs in to storage with Entra ID.
  storage_use_azuread = true
}

variables {
  containers = ["reports"]
  tags       = { environment = "test", managed_by = "Terraform", test = "apply" }
}

run "setup" {
  module {
    source = "./tests/setup"
  }
}

run "deploy_defaults" {
  command = apply

  variables {
    storage_account_name = run.setup.storage_account_name
  }

  assert {
    condition     = output.storage_account_name == run.setup.storage_account_name && endswith(output.storage_account_id, "/storageAccounts/${run.setup.storage_account_name}")
    error_message = "The storage account should exist with the requested name."
  }

  assert {
    condition     = azurerm_storage_account.this.public_network_access == "Disabled" && output.public_network_access_enabled == false
    error_message = "Public network access should be Disabled in Azure."
  }

  assert {
    condition     = azurerm_storage_account.this.shared_access_key_enabled == false && azurerm_storage_account.this.allow_nested_items_to_be_public == false
    error_message = "Account keys and anonymous blob access should be off in Azure."
  }

  assert {
    condition     = azurerm_storage_account.this.min_tls_version == "TLS1_2" && azurerm_storage_account.this.infrastructure_encryption_enabled
    error_message = "TLS 1.2 and infrastructure encryption should be on in Azure."
  }

  assert {
    condition     = azurerm_storage_account.this.blob_properties[0].versioning_enabled && azurerm_storage_account.this.blob_properties[0].delete_retention_policy[0].days == 7
    error_message = "Blob versioning and 7-day soft delete should be on in Azure."
  }

  assert {
    condition     = azurerm_storage_container.this["reports"].container_access_type == "private"
    error_message = "The reports container should exist and be private."
  }

  assert {
    condition     = azurerm_storage_account.this.tags["test"] == "apply"
    error_message = "Tags should reach the storage account."
  }
}
