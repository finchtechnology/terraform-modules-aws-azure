# aws/network

A VPC with one public and one private subnet in each of two or three availability zones, an internet gateway, an optional single NAT gateway (off by default), VPC flow logs (CloudWatch Logs by default, or an existing S3 bucket), and the default security group locked down with no rules.

## Usage

```hcl
module "network" {
  source = "git::https://github.com/finchtechnology/terraform-modules-aws-azure.git//modules/aws/network?ref=aws-network-v1.0.0"

  name       = "demo"
  cidr_block = "10.0.0.0/16"
  az_count   = 2

  tags = {
    environment = "sandbox"
    managed_by  = "Terraform"
  }
}
```

A runnable example is in [examples/aws-network](../../../examples/aws-network).

Pin a release tag. From `aws-network-v1.0.0` the module follows semantic versioning: a change that breaks existing callers (a renamed or removed input or output, or a change that replaces resources) bumps the major version, and the [changelog](CHANGELOG.md) says what changed.

## Design notes

- Subnets are carved from `cidr_block` with `subnet_newbits` (default 8, so a /16 gives /24 subnets). Public subnets take the first blocks and private subnets start halfway through the range, so adding a zone later never renumbers an existing subnet.
- Public subnets don't assign public IPs on launch; attach one explicitly when it's needed.
- Private subnets share one route table. With `enable_nat_gateway = true`, it gets a default route to a single NAT gateway in the first zone. That keeps the cost to one gateway, at the price of zone redundancy.
- Flow logs to CloudWatch create a log group named `/vpc/<name>/flow-logs` and an IAM role named `<name>-vpc-flow-logs`, which only the VPC Flow Logs service in this account can assume.
- The provider is configured by the caller; this module has no provider block.

## Tests

```bash
terraform -chdir=modules/aws/network test -filter=tests/network.mock.tftest.hcl
```

The mocked tests need no AWS credentials and run on every pull request.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| terraform | >= 1.17 |
| aws | ~> 6.0 |

## Providers

| Name | Version |
|------|---------|
| aws | ~> 6.0 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [aws_cloudwatch_log_group.flow_logs](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_group) | resource |
| [aws_default_security_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/default_security_group) | resource |
| [aws_eip.nat](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/eip) | resource |
| [aws_flow_log.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/flow_log) | resource |
| [aws_iam_role.flow_logs](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy.flow_logs](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy) | resource |
| [aws_internet_gateway.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/internet_gateway) | resource |
| [aws_nat_gateway.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/nat_gateway) | resource |
| [aws_route.private_nat](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route) | resource |
| [aws_route.public_internet](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route) | resource |
| [aws_route_table.private](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table) | resource |
| [aws_route_table.public](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table) | resource |
| [aws_route_table_association.private](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table_association) | resource |
| [aws_route_table_association.public](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table_association) | resource |
| [aws_subnet.private](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/subnet) | resource |
| [aws_subnet.public](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/subnet) | resource |
| [aws_vpc.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc) | resource |
| [aws_availability_zones.available](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/availability_zones) | data source |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| availability\_zones | Zones to use, in order (for example `["us-east-1a", "us-east-1b"]`). Null takes the first az\_count zones the region offers. | `list(string)` | `null` | no |
| az\_count | Number of availability zones to spread subnets across when availability\_zones is null. Each zone gets one public and one private subnet. | `number` | `2` | no |
| cidr\_block | IPv4 CIDR block for the VPC. | `string` | `"10.0.0.0/16"` | no |
| enable\_flow\_logs | Capture VPC flow logs. | `bool` | `true` | no |
| enable\_nat\_gateway | Create one NAT gateway (in the first public subnet) so private subnets can reach the internet. Off by default because NAT gateways bill hourly. | `bool` | `false` | no |
| flow\_log\_destination\_type | Where flow logs go: `cloud-watch-logs` (a log group this module creates) or `s3` (an existing bucket). | `string` | `"cloud-watch-logs"` | no |
| flow\_log\_kms\_key\_arn | KMS key ARN to encrypt the flow log group. Null uses CloudWatch Logs' default encryption. | `string` | `null` | no |
| flow\_log\_retention\_days | Days to keep flow logs in CloudWatch Logs. | `number` | `7` | no |
| flow\_log\_s3\_bucket\_arn | ARN of an existing S3 bucket for flow logs. Required when flow\_log\_destination\_type is `s3`. | `string` | `null` | no |
| flow\_log\_traffic\_type | Traffic to log: ACCEPT, REJECT or ALL. | `string` | `"ALL"` | no |
| name | Name prefix for every resource (for example `demo`). Lowercase letters, digits and hyphens. | `string` | n/a | yes |
| subnet\_newbits | Bits added to the VPC prefix for each subnet (8 turns a /16 into /24 subnets). | `number` | `8` | no |
| tags | Tags applied to every resource. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| availability\_zones | Availability zones the subnets are in, in order. |
| default\_security\_group\_id | ID of the VPC's default security group (no rules). |
| flow\_log\_group\_name | CloudWatch log group for flow logs, or null when flow logs go to S3 or are off. |
| flow\_log\_id | ID of the VPC flow log, or null when flow logs are off. |
| internet\_gateway\_id | ID of the internet gateway. |
| nat\_gateway\_id | ID of the NAT gateway, or null when enable\_nat\_gateway is false. |
| private\_route\_table\_id | ID of the route table shared by the private subnets. |
| private\_subnet\_ids | Private subnet IDs, in availability zone order. |
| public\_route\_table\_id | ID of the public route table. |
| public\_subnet\_ids | Public subnet IDs, in availability zone order. |
| vpc\_cidr\_block | CIDR block of the VPC. |
| vpc\_id | ID of the VPC. |
<!-- END_TF_DOCS -->
