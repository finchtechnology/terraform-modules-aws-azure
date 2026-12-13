# Example: aws/budget

A $20 monthly cost budget that emails contact@finchtechsolutions.com when actual spend passes 80% and 100%, and when the month's forecast passes 100%.

The sandbox has no Budgets, so there you can only plan it:

```bash
cd examples/aws-budget
terraform init
terraform plan
```

In a real account, `terraform apply` creates it and `terraform destroy` removes it.

Cost: see [AWS Budgets pricing](https://aws.amazon.com/aws-cost-management/aws-budgets/pricing/).
