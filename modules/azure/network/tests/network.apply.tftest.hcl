# Apply-mode test: deploys the module into the live Azure sandbox's resource group, checks what
# Azure returned, then destroys everything. Run locally (the sandbox's GitHub identity can't be
# granted roles) after `az login`, with ARM_SUBSCRIPTION_ID and TF_VAR_resource_group_name set:
#   scripts/apply-tests.sh azure
# Mocked tests in network.mock.tftest.hcl run on every PR without credentials.

provider "azurerm" {
  features {}

  # The sandbox identity can't register resource providers.
  resource_provider_registrations = "none"
}

variables {
  name = "finch-apply-test"
  tags = { environment = "test", managed_by = "Terraform", test = "apply" }
}

run "deploy_defaults" {
  command = apply

  assert {
    condition     = output.vnet_name == "finch-apply-test-vnet" && endswith(output.vnet_id, "/virtualNetworks/finch-apply-test-vnet")
    error_message = "The virtual network should exist with the expected name."
  }

  assert {
    condition     = toset(keys(output.subnet_ids)) == toset(["app", "data"]) && toset(keys(output.nsg_ids)) == toset(["app", "data"])
    error_message = "Expected the app and data subnets, each with its own NSG."
  }

  assert {
    condition     = alltrue([for s in azurerm_subnet.this : s.default_outbound_access_enabled == false])
    error_message = "Default outbound access should be off on every subnet."
  }

  assert {
    condition     = length(azurerm_subnet_network_security_group_association.this) == 2
    error_message = "Each subnet should be associated with its NSG."
  }

  assert {
    condition     = output.nat_gateway_id == null
    error_message = "No NAT gateway should be created by default."
  }

  assert {
    condition     = azurerm_virtual_network.this.tags["test"] == "apply"
    error_message = "Tags should reach the virtual network."
  }
}
