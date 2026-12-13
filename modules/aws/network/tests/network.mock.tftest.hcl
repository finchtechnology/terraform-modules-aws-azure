# Mocked tests: no AWS credentials needed. Run with
#   terraform test -filter=tests/network.mock.tftest.hcl

mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = {
      names = ["us-east-1a", "us-east-1b", "us-east-1c"]
    }
  }

  # Resources whose ARNs feed validated arguments need ARN-shaped mock values.
  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::000000000000:role/test-vpc-flow-logs"
    }
  }

  mock_resource "aws_cloudwatch_log_group" {
    defaults = {
      arn = "arn:aws:logs:us-east-1:000000000000:log-group:/vpc/test/flow-logs"
    }
  }

  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "000000000000"
    }
  }
}

variables {
  name = "test"
  tags = { environment = "test", managed_by = "Terraform" }
}

run "defaults" {
  command = plan

  assert {
    condition     = length(aws_subnet.public) == 2 && length(aws_subnet.private) == 2
    error_message = "Expected one public and one private subnet in each of 2 zones by default."
  }

  assert {
    condition     = aws_subnet.public["us-east-1a"].cidr_block == "10.0.0.0/24" && aws_subnet.public["us-east-1b"].cidr_block == "10.0.1.0/24"
    error_message = "Public subnets should take the first blocks of the VPC range."
  }

  assert {
    condition     = aws_subnet.private["us-east-1a"].cidr_block == "10.0.128.0/24" && aws_subnet.private["us-east-1b"].cidr_block == "10.0.129.0/24"
    error_message = "Private subnets should start halfway through the VPC range."
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 0 && length(aws_eip.nat) == 0 && length(aws_route.private_nat) == 0
    error_message = "NAT gateway must be off by default."
  }

  assert {
    condition     = alltrue([for s in aws_subnet.public : s.map_public_ip_on_launch == false])
    error_message = "Public subnets must not assign public IPs on launch."
  }

  assert {
    condition     = length(aws_flow_log.this) == 1 && aws_flow_log.this[0].log_destination_type == "cloud-watch-logs" && aws_flow_log.this[0].traffic_type == "ALL"
    error_message = "Flow logs should be on, to CloudWatch Logs, for all traffic by default."
  }

  assert {
    condition     = aws_cloudwatch_log_group.flow_logs[0].retention_in_days == 7
    error_message = "Flow log retention should default to 7 days."
  }

  assert {
    condition     = strcontains(aws_iam_role.flow_logs[0].name, "flow-logs")
    error_message = "The flow log role name must contain flow-logs (the sandbox apply role is scoped to it)."
  }

  assert {
    condition     = aws_vpc.this.tags["environment"] == "test" && aws_vpc.this.tags["Name"] == "test"
    error_message = "Tags and the Name tag should be applied to the VPC."
  }

  assert {
    condition     = alltrue([for s in aws_subnet.private : s.tags["managed_by"] == "Terraform" && s.tags["tier"] == "private"])
    error_message = "Tags should be applied to every private subnet."
  }
}

run "nat_and_three_zones" {
  command = plan

  variables {
    az_count           = 3
    enable_nat_gateway = true
  }

  assert {
    condition     = length(aws_subnet.public) == 3 && length(aws_subnet.private) == 3
    error_message = "Expected 3 public and 3 private subnets."
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 1 && length(aws_route.private_nat) == 1
    error_message = "Expected one NAT gateway and a default route to it from the private route table."
  }
}

run "flow_logs_to_s3" {
  command = plan

  variables {
    flow_log_destination_type = "s3"
    flow_log_s3_bucket_arn    = "arn:aws:s3:::finch-flow-logs-test"
  }

  assert {
    condition     = length(aws_cloudwatch_log_group.flow_logs) == 0 && length(aws_iam_role.flow_logs) == 0
    error_message = "No log group or role should be created when flow logs go to S3."
  }

  assert {
    condition     = aws_flow_log.this[0].log_destination == "arn:aws:s3:::finch-flow-logs-test"
    error_message = "Flow logs should point at the given bucket."
  }
}

run "flow_logs_off" {
  command = plan

  variables {
    enable_flow_logs = false
  }

  assert {
    condition     = length(aws_flow_log.this) == 0 && length(aws_cloudwatch_log_group.flow_logs) == 0
    error_message = "No flow log resources should be created when flow logs are off."
  }
}

run "s3_destination_needs_bucket" {
  command = plan

  variables {
    flow_log_destination_type = "s3"
  }

  expect_failures = [aws_vpc.this]
}

run "pinned_zones" {
  command = plan

  variables {
    availability_zones = ["us-east-1c", "us-east-1a"]
  }

  assert {
    condition     = aws_subnet.public["us-east-1c"].cidr_block == "10.0.0.0/24" && aws_subnet.private["us-east-1a"].cidr_block == "10.0.129.0/24"
    error_message = "Pinned zones should be used in the order given."
  }
}

run "rejects_bad_name" {
  command = plan

  variables {
    name = "Bad_Name"
  }

  expect_failures = [var.name]
}

run "rejects_one_zone" {
  command = plan

  variables {
    az_count = 1
  }

  expect_failures = [var.az_count]
}

run "apply_with_mocks" {
  # Mocked apply: checks the outputs line up with the resources, still without AWS.
  assert {
    condition     = length(output.public_subnet_ids) == 2 && length(output.private_subnet_ids) == 2
    error_message = "Subnet ID outputs should list one ID per zone."
  }

  assert {
    condition     = output.nat_gateway_id == null && output.flow_log_group_name == "/vpc/test/flow-logs"
    error_message = "nat_gateway_id should be null and the flow log group named /vpc/<name>/flow-logs."
  }
  assert {
    condition     = length(aws_default_security_group.this.ingress) == 0 && length(aws_default_security_group.this.egress) == 0
    error_message = "The default security group must have no rules."
  }
}
