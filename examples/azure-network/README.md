# Example: azure/network

Deploys the network module with its defaults into an existing resource group: an `app` and a `data` subnet, each with its own network security group, and no NAT gateway.

```bash
az login
export ARM_SUBSCRIPTION_ID="$(az account show --query id --output tsv)"
cd examples/azure-network
terraform init
terraform apply -var="resource_group_name=<the sandbox resource group>"
terraform destroy -var="resource_group_name=<the sandbox resource group>"
```

Cost: virtual networks, subnets and network security groups are free. Turning on `enable_nat_gateway` adds an hourly NAT gateway charge, a public IP charge, and data processing, so leave it off unless you need it.
