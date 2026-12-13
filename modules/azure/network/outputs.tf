output "location" {
  description = "Region the network is in."
  value       = local.location
}

output "nat_gateway_id" {
  description = "ID of the NAT gateway, or null when enable_nat_gateway is false."
  value       = try(azurerm_nat_gateway.this[0].id, null)
}

output "nat_public_ip" {
  description = "Outbound public IP address of the NAT gateway, or null when enable_nat_gateway is false."
  value       = try(azurerm_public_ip.nat[0].ip_address, null)
}

output "nsg_ids" {
  description = "Network security group IDs, keyed by subnet key."
  value       = { for k, v in azurerm_network_security_group.this : k => v.id }
}

output "subnet_ids" {
  description = "Subnet IDs, keyed by subnet key."
  value       = { for k, v in azurerm_subnet.this : k => v.id }
}

output "vnet_id" {
  description = "ID of the virtual network."
  value       = azurerm_virtual_network.this.id
}

output "vnet_name" {
  description = "Name of the virtual network."
  value       = azurerm_virtual_network.this.name
}
