# Mocked tests: no Azure credentials needed. Run with
#   terraform test -filter=tests/network.mock.tftest.hcl

mock_provider "azurerm" {
  mock_data "azurerm_resource_group" {
    defaults = {
      location = "eastus"
    }
  }

  # IDs that feed other resources need Azure-shaped mock values.
  mock_resource "azurerm_virtual_network" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/test-vnet"
    }
  }

  mock_resource "azurerm_subnet" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/test-vnet/subnets/test-app"
    }
  }

  mock_resource "azurerm_network_security_group" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/test-app-nsg"
    }
  }

  mock_resource "azurerm_nat_gateway" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/natGateways/test-nat"
    }
  }

  mock_resource "azurerm_public_ip" {
    defaults = {
      id         = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/publicIPAddresses/test-nat-pip"
      ip_address = "203.0.113.10"
    }
  }
}

variables {
  name                = "test"
  resource_group_name = "rg-test"
  tags                = { environment = "test", managed_by = "Terraform" }
}

run "defaults" {
  command = plan

  assert {
    condition     = azurerm_virtual_network.this.location == "eastus" && azurerm_virtual_network.this.address_space == toset(["10.1.0.0/16"])
    error_message = "The VNet should use the resource group's location and the default address space."
  }

  assert {
    condition     = azurerm_subnet.this["app"].address_prefixes == tolist(["10.1.0.0/24"]) && azurerm_subnet.this["data"].address_prefixes == tolist(["10.1.1.0/24"])
    error_message = "Default subnets should be app and data, the first two /24 blocks."
  }

  assert {
    condition     = alltrue([for s in azurerm_subnet.this : s.default_outbound_access_enabled == false])
    error_message = "Subnets must not have default outbound internet access."
  }

  assert {
    condition     = length(azurerm_network_security_group.this) == 2 && length(azurerm_subnet_network_security_group_association.this) == 2
    error_message = "Every subnet needs its own network security group."
  }

  assert {
    condition     = length(azurerm_nat_gateway.this) == 0 && length(azurerm_public_ip.nat) == 0 && length(azurerm_subnet_nat_gateway_association.this) == 0
    error_message = "NAT gateway must be off by default."
  }

  assert {
    condition     = length(azurerm_network_security_rule.this) == 0
    error_message = "No extra security rules by default."
  }

  assert {
    condition     = azurerm_virtual_network.this.tags["environment"] == "test" && azurerm_network_security_group.this["app"].tags["managed_by"] == "Terraform"
    error_message = "Tags should be applied."
  }
}

run "explicit_location" {
  command = plan

  variables {
    location = "westus2"
  }

  assert {
    condition     = azurerm_virtual_network.this.location == "westus2"
    error_message = "An explicit location should win over the resource group's."
  }
}

run "custom_subnets_rules_and_nat" {
  command = plan

  variables {
    enable_nat_gateway = true
    subnets = {
      web     = { address_prefix = "10.1.10.0/24", service_endpoints = ["Microsoft.Storage"] }
      private = { address_prefix = "10.1.20.0/24", nat = false }
    }
    nsg_rules = {
      web = [{
        name                    = "allow-https"
        priority                = 100
        direction               = "Inbound"
        access                  = "Allow"
        protocol                = "Tcp"
        source_address_prefix   = "Internet"
        destination_port_ranges = ["443"]
      }]
    }
  }

  assert {
    condition     = length(azurerm_subnet.this) == 2 && azurerm_subnet.this["web"].service_endpoint[0].service == "Microsoft.Storage"
    error_message = "Custom subnets and service endpoints should be used."
  }

  assert {
    condition     = length(azurerm_nat_gateway.this) == 1 && azurerm_public_ip.nat[0].sku == "Standard"
    error_message = "Expected one Standard NAT gateway with a public IP."
  }

  assert {
    condition     = keys(azurerm_subnet_nat_gateway_association.this) == ["web"]
    error_message = "Only subnets with nat = true should route through the NAT gateway."
  }

  assert {
    condition     = azurerm_network_security_rule.this["web/allow-https"].priority == 100 && azurerm_network_security_rule.this["web/allow-https"].network_security_group_name == "test-web-nsg"
    error_message = "The rule should land on the web subnet's security group."
  }
}

run "rejects_ssh_from_internet" {
  command = plan

  variables {
    nsg_rules = {
      app = [{
        name                    = "ssh"
        priority                = 100
        direction               = "Inbound"
        access                  = "Allow"
        protocol                = "Tcp"
        source_address_prefix   = "*"
        destination_port_ranges = ["22"]
      }]
    }
  }

  expect_failures = [var.nsg_rules]
}

run "rejects_rules_for_unknown_subnet" {
  command = plan

  variables {
    nsg_rules = {
      missing = [{
        name                    = "allow-https"
        priority                = 100
        direction               = "Inbound"
        access                  = "Allow"
        protocol                = "Tcp"
        source_address_prefix   = "Internet"
        destination_port_ranges = ["443"]
      }]
    }
  }

  expect_failures = [var.nsg_rules]
}

run "rejects_bad_name" {
  command = plan

  variables {
    name = "Bad_Name"
  }

  expect_failures = [var.name]
}

run "apply_with_mocks" {
  variables {
    enable_nat_gateway = true
  }

  assert {
    condition     = keys(output.subnet_ids) == ["app", "data"] && keys(output.nsg_ids) == ["app", "data"]
    error_message = "Subnet and NSG ID outputs should be keyed by subnet key."
  }

  assert {
    condition     = output.nat_public_ip == "203.0.113.10" && output.vnet_name == "test-vnet"
    error_message = "NAT public IP and VNet name outputs should be set."
  }
}
