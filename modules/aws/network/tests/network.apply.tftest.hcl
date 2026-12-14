# Apply-mode test: deploys the module in a live AWS sandbox, checks what AWS returned, then
# destroys everything. Needs AWS credentials (the sandbox apply role in CI). Run with
#   scripts/apply-tests.sh aws
# Mocked tests in network.mock.tftest.hcl run on every PR without credentials.

provider "aws" {
  region = "us-east-1"
}

variables {
  name = "finch-apply-test"
  tags = { environment = "test", managed_by = "Terraform", test = "apply" }
}

run "deploy_defaults" {
  command = apply

  assert {
    condition     = startswith(output.vpc_id, "vpc-") && output.vpc_cidr_block == "10.0.0.0/16"
    error_message = "The VPC should exist with the default CIDR block."
  }

  assert {
    condition     = length(output.public_subnet_ids) == 2 && length(output.private_subnet_ids) == 2
    error_message = "Expected two public and two private subnets."
  }

  assert {
    condition     = length(toset([for s in aws_subnet.private : s.availability_zone])) == 2
    error_message = "Private subnets should be in two different zones."
  }

  assert {
    condition     = length(aws_default_security_group.this.ingress) == 0 && length(aws_default_security_group.this.egress) == 0
    error_message = "The default security group should have no rules."
  }

  assert {
    condition     = output.nat_gateway_id == null
    error_message = "No NAT gateway should be created by default."
  }

  assert {
    condition     = startswith(output.flow_log_id, "fl-") && output.flow_log_group_name == "/vpc/finch-apply-test/flow-logs"
    error_message = "Flow logs should be on, writing to /vpc/finch-apply-test/flow-logs."
  }

  assert {
    condition     = aws_vpc.this.tags["test"] == "apply"
    error_message = "Tags should reach the VPC."
  }
}
