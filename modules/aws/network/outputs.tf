output "availability_zones" {
  description = "Availability zones the subnets are in, in order."
  value       = local.azs
}

output "default_security_group_id" {
  description = "ID of the VPC's default security group (no rules)."
  value       = aws_default_security_group.this.id
}

output "flow_log_group_name" {
  description = "CloudWatch log group for flow logs, or null when flow logs go to S3 or are off."
  value       = try(aws_cloudwatch_log_group.flow_logs[0].name, null)
}

output "flow_log_id" {
  description = "ID of the VPC flow log, or null when flow logs are off."
  value       = try(aws_flow_log.this[0].id, null)
}

output "internet_gateway_id" {
  description = "ID of the internet gateway."
  value       = aws_internet_gateway.this.id
}

output "nat_gateway_id" {
  description = "ID of the NAT gateway, or null when enable_nat_gateway is false."
  value       = try(aws_nat_gateway.this[0].id, null)
}

output "private_route_table_id" {
  description = "ID of the route table shared by the private subnets."
  value       = aws_route_table.private.id
}

output "private_subnet_ids" {
  description = "Private subnet IDs, in availability zone order."
  value       = [for az in local.azs : aws_subnet.private[az].id]
}

output "public_route_table_id" {
  description = "ID of the public route table."
  value       = aws_route_table.public.id
}

output "public_subnet_ids" {
  description = "Public subnet IDs, in availability zone order."
  value       = [for az in local.azs : aws_subnet.public[az].id]
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC."
  value       = aws_vpc.this.cidr_block
}

output "vpc_id" {
  description = "ID of the VPC."
  value       = aws_vpc.this.id
}
