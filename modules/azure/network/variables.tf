variable "name" {
  description = "Name prefix for every resource (for example `demo`). Lowercase letters, digits and hyphens."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,30}[a-z0-9]$", var.name))
    error_message = "name must be 3 to 32 lowercase letters, digits or hyphens, and not start or end with a hyphen."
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

variable "address_space" {
  description = "IPv4 CIDR block for the virtual network."
  type        = string
  default     = "10.1.0.0/16"

  validation {
    condition     = can(cidrhost(var.address_space, 0)) && tonumber(split("/", var.address_space)[1]) <= 24
    error_message = "address_space must be a valid IPv4 CIDR block of /24 or larger."
  }
}

variable "subnets" {
  description = <<-EOT
    Subnets to create, keyed by short name. Each gets its own network security group.
    address_prefix: CIDR inside address_space. nat: route outbound traffic through the NAT gateway
    (only when enable_nat_gateway is true). service_endpoints: optional service endpoints.
    Null creates two /24 subnets, `app` and `data`, at the start of address_space.
  EOT
  type = map(object({
    address_prefix    = string
    nat               = optional(bool, true)
    service_endpoints = optional(list(string), [])
  }))
  default = null

  validation {
    condition     = var.subnets == null || try(length(var.subnets) > 0 && alltrue([for k, s in var.subnets : can(regex("^[a-z0-9-]{1,40}$", k)) && can(cidrhost(s.address_prefix, 0))]), false)
    error_message = "subnets keys must be 1 to 40 lowercase letters, digits or hyphens, and each address_prefix a valid CIDR block."
  }
}

variable "nsg_rules" {
  description = <<-EOT
    Extra security rules per subnet key, on top of Azure's defaults (traffic inside the VNet and
    from the load balancer allowed, everything else from outside denied). Each rule needs a unique
    priority between 100 and 4096 within its subnet.
  EOT
  type = map(list(object({
    name                       = string
    priority                   = number
    direction                  = string
    access                     = string
    protocol                   = string
    source_address_prefix      = string
    destination_port_ranges    = list(string)
    source_port_range          = optional(string, "*")
    destination_address_prefix = optional(string, "*")
  })))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.nsg_rules) : contains(var.subnets != null ? keys(var.subnets) : ["app", "data"], k)])
    error_message = "Every key in nsg_rules must match a subnet key."
  }

  validation {
    condition = alltrue(flatten([for rules in values(var.nsg_rules) : [for r in rules : (
      contains(["Inbound", "Outbound"], r.direction) && contains(["Allow", "Deny"], r.access) &&
      contains(["Tcp", "Udp", "Icmp", "Esp", "Ah", "*"], r.protocol) && r.priority >= 100 && r.priority <= 4096
    )]]))
    error_message = "Each rule needs direction Inbound or Outbound, access Allow or Deny, a valid protocol and a priority from 100 to 4096."
  }

  validation {
    condition = !anytrue(flatten([for rules in values(var.nsg_rules) : [for r in rules : (
      r.direction == "Inbound" && r.access == "Allow" && contains(["*", "0.0.0.0/0", "Internet", "Any"], r.source_address_prefix) &&
      anytrue([for p in r.destination_port_ranges : contains(["*", "22", "3389"], p)])
    )]]))
    error_message = "Rules must not allow SSH (22), RDP (3389) or all ports inbound from the internet."
  }
}

variable "enable_nat_gateway" {
  description = "Create a NAT gateway with one static public IP for outbound traffic from subnets with nat = true. Off by default because it bills hourly."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
