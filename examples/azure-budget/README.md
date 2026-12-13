# Example: azure/budget

A monthly budget of 20 (in the billing currency) on an existing resource group that emails contact@finchtechsolutions.com when actual spend passes 80% and 100%, and when the month's forecast passes 100%.

The sandbox has no cost or budget access, so there you can only plan it:

```bash
az login
export ARM_SUBSCRIPTION_ID="$(az account show --query id --output tsv)"
cd examples/azure-budget
terraform init
terraform plan -var="resource_group_name=<the sandbox resource group>"
```

In a real subscription, `terraform apply` creates it and `terraform destroy` removes it.

Cost: Azure budgets are free.
