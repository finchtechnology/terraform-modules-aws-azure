# azure/network

A virtual network in an existing resource group, with subnets that each get their own network security group, no default outbound internet access, and an optional NAT gateway with one static public IP (off by default).

## Usage

```hcl
module "network" {
  source = "git::https://github.com/finchtechnology/terraform-modules-aws-azure.git//modules/azure/network?ref=azure-network-v1.0.0"

  name                = "demo"
  resource_group_name = "rg-demo"
  address_space       = "10.1.0.0/16"

  nsg_rules = {
    app = [{
      name                    = "allow-https"
      priority                = 100
      direction               = "Inbound"
      access                  = "Allow"
      protocol                = "Tcp"
      source_address_prefix   = "Internet"
      destination_port_ranges = ["443"]
    }]
  }

  tags = {
    environment = "sandbox"
    managed_by  = "Terraform"
  }
}
```

A runnable example is in [examples/azure-network](../../../examples/azure-network).

Pin a release tag. From `azure-network-v1.0.0` the module follows semantic versioning: a change that breaks existing callers (a renamed or removed input or output, or a change that replaces resources) bumps the major version, and the [changelog](CHANGELOG.md) says what changed.

## Design notes

- The module takes an existing `resource_group_name` and never creates a resource group. `location` defaults to the resource group's.
- With `subnets = null` you get two /24 subnets, `app` and `data`, at the start of `address_space`. Pass a map to define your own.
- Every subnet has its own network security group, with Azure's default rules (traffic inside the VNet and from the load balancer allowed, everything else inbound denied). `nsg_rules` adds rules per subnet. Rules that open SSH, RDP or all ports to the internet are rejected at plan time.
- Subnets have `default_outbound_access_enabled = false`, so nothing reaches the internet by accident. With `enable_nat_gateway = true`, subnets with `nat = true` (the default) send outbound traffic through one NAT gateway with a static public IP.
- No flow logs: VNet flow logs need Network Watcher, which the sandbox doesn't allow. Add them in the calling stack where it is available.
- The provider is configured by the caller; this module has no provider block.

## Tests

```bash
terraform -chdir=modules/azure/network test -filter=tests/network.mock.tftest.hcl
```

The mocked tests need no Azure credentials and run on every pull request.

The apply-mode tests deploy into a live sandbox resource group and destroy what they create. Run them locally after `az login`:

```bash
ARM_SUBSCRIPTION_ID=... TF_VAR_resource_group_name=... scripts/apply-tests.sh azure modules/azure/network
```

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| terraform | >= 1.17 |
| azurerm | ~> 5.0 |

## Providers

| Name | Version |
|------|---------|
| azurerm | ~> 5.0 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [azurerm_nat_gateway.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/nat_gateway) | resource |
| [azurerm_nat_gateway_public_ip_association.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/nat_gateway_public_ip_association) | resource |
| [azurerm_network_security_group.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_security_group) | resource |
| [azurerm_network_security_rule.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_security_rule) | resource |
| [azurerm_public_ip.nat](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/public_ip) | resource |
| [azurerm_subnet.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/subnet) | resource |
| [azurerm_subnet_nat_gateway_association.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/subnet_nat_gateway_association) | resource |
| [azurerm_subnet_network_security_group_association.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/subnet_network_security_group_association) | resource |
| [azurerm_virtual_network.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/virtual_network) | resource |
| [azurerm_resource_group.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/resource_group) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| address\_space | IPv4 CIDR block for the virtual network. | `string` | `"10.1.0.0/16"` | no |
| enable\_nat\_gateway | Create a NAT gateway with one static public IP for outbound traffic from subnets with nat = true. Off by default because it bills hourly. | `bool` | `false` | no |
| location | Azure region (for example `eastus`). Null uses the resource group's location. | `string` | `null` | no |
| name | Name prefix for every resource (for example `demo`). Lowercase letters, digits and hyphens. | `string` | n/a | yes |
| nsg\_rules | Extra security rules per subnet key, on top of Azure's defaults (traffic inside the VNet and<br/>from the load balancer allowed, everything else from outside denied). Each rule needs a unique<br/>priority between 100 and 4096 within its subnet. | <pre>map(list(object({<br/>    name                       = string<br/>    priority                   = number<br/>    direction                  = string<br/>    access                     = string<br/>    protocol                   = string<br/>    source_address_prefix      = string<br/>    destination_port_ranges    = list(string)<br/>    source_port_range          = optional(string, "*")<br/>    destination_address_prefix = optional(string, "*")<br/>  })))</pre> | `{}` | no |
| resource\_group\_name | Name of an existing resource group to deploy into. This module never creates a resource group. | `string` | n/a | yes |
| subnets | Subnets to create, keyed by short name. Each gets its own network security group.<br/>address\_prefix: CIDR inside address\_space. nat: route outbound traffic through the NAT gateway<br/>(only when enable\_nat\_gateway is true). service\_endpoints: optional service endpoints.<br/>Null creates two /24 subnets, `app` and `data`, at the start of address\_space. | <pre>map(object({<br/>    address_prefix    = string<br/>    nat               = optional(bool, true)<br/>    service_endpoints = optional(list(string), [])<br/>  }))</pre> | `null` | no |
| tags | Tags applied to every resource. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| location | Region the network is in. |
| nat\_gateway\_id | ID of the NAT gateway, or null when enable\_nat\_gateway is false. |
| nat\_public\_ip | Outbound public IP address of the NAT gateway, or null when enable\_nat\_gateway is false. |
| nsg\_ids | Network security group IDs, keyed by subnet key. |
| subnet\_ids | Subnet IDs, keyed by subnet key. |
| vnet\_id | ID of the virtual network. |
| vnet\_name | Name of the virtual network. |
<!-- END_TF_DOCS -->
