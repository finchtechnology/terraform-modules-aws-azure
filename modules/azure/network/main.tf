data "azurerm_resource_group" "this" {
  name = var.resource_group_name
}

locals {
  location = coalesce(var.location, data.azurerm_resource_group.this.location)

  subnets = var.subnets != null ? var.subnets : {
    app  = { address_prefix = cidrsubnet(var.address_space, 8, 0), nat = true, service_endpoints = [] }
    data = { address_prefix = cidrsubnet(var.address_space, 8, 1), nat = true, service_endpoints = [] }
  }

  nat_subnets = var.enable_nat_gateway ? { for k, s in local.subnets : k => s if s.nat } : {}

  nsg_rules = flatten([
    for subnet, rules in var.nsg_rules : [for r in rules : merge(r, { subnet = subnet })]
  ])
}

resource "azurerm_virtual_network" "this" {
  address_space       = [var.address_space]
  location            = local.location
  name                = "${var.name}-vnet"
  resource_group_name = var.resource_group_name

  tags = var.tags
}

resource "azurerm_subnet" "this" {
  for_each = local.subnets

  address_prefixes     = [each.value.address_prefix]
  name                 = "${var.name}-${each.key}"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.this.name

  # No implicit internet access: outbound goes through the NAT gateway, or nowhere.
  default_outbound_access_enabled = false

  dynamic "service_endpoint" {
    for_each = each.value.service_endpoints

    content {
      service = service_endpoint.value
    }
  }
}

resource "azurerm_network_security_group" "this" {
  for_each = local.subnets

  location            = local.location
  name                = "${var.name}-${each.key}-nsg"
  resource_group_name = var.resource_group_name

  tags = var.tags
}

resource "azurerm_network_security_rule" "this" {
  for_each = { for r in local.nsg_rules : "${r.subnet}/${r.name}" => r }

  access                      = each.value.access
  destination_address_prefix  = each.value.destination_address_prefix
  destination_port_ranges     = each.value.destination_port_ranges
  direction                   = each.value.direction
  name                        = each.value.name
  network_security_group_name = azurerm_network_security_group.this[each.value.subnet].name
  priority                    = each.value.priority
  protocol                    = each.value.protocol
  resource_group_name         = var.resource_group_name
  source_address_prefix       = each.value.source_address_prefix
  source_port_range           = each.value.source_port_range
}

resource "azurerm_subnet_network_security_group_association" "this" {
  for_each = local.subnets

  network_security_group_id = azurerm_network_security_group.this[each.key].id
  subnet_id                 = azurerm_subnet.this[each.key].id
}

resource "azurerm_public_ip" "nat" {
  count = var.enable_nat_gateway ? 1 : 0

  allocation_method   = "Static"
  location            = local.location
  name                = "${var.name}-nat-pip"
  resource_group_name = var.resource_group_name
  sku                 = "Standard"

  tags = var.tags
}

resource "azurerm_nat_gateway" "this" {
  count = var.enable_nat_gateway ? 1 : 0

  location            = local.location
  name                = "${var.name}-nat"
  resource_group_name = var.resource_group_name
  sku_name            = "Standard"

  tags = var.tags
}

resource "azurerm_nat_gateway_public_ip_association" "this" {
  count = var.enable_nat_gateway ? 1 : 0

  nat_gateway_id       = azurerm_nat_gateway.this[0].id
  public_ip_address_id = azurerm_public_ip.nat[0].id
}

resource "azurerm_subnet_nat_gateway_association" "this" {
  for_each = local.nat_subnets

  nat_gateway_id = azurerm_nat_gateway.this[0].id
  subnet_id      = azurerm_subnet.this[each.key].id
}
