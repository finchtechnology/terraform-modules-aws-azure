# Example: aws/network

Deploys the network module with its defaults: two zones, no NAT gateway, and flow logs to CloudWatch Logs.

```bash
cd examples/aws-network
terraform init
terraform apply
terraform destroy
```

Cost: VPCs, subnets, route tables and the internet gateway are free. Flow logs to CloudWatch Logs cost a few cents a day at most for an idle VPC. Turning on `enable_nat_gateway` adds an hourly NAT gateway charge plus data processing, so leave it off unless you need it.
