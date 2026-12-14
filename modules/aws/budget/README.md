# aws/budget

A monthly (or quarterly, or yearly) AWS cost budget that emails alerts when actual spend passes set percentages of the limit (80% and 100% by default) and when forecast spend for the period passes 100%. Optional cost filters narrow it to a tag, service or other dimension.

## Usage

```hcl
module "budget" {
  source = "git::https://github.com/finchtechnology/terraform-modules-aws-azure.git//modules/aws/budget?ref=aws-budget-v1.0.0"

  name         = "demo-monthly"
  limit_amount = 20
  alert_emails = ["contact@finchtechsolutions.com"]
}
```

A runnable example is in [examples/aws-budget](../../../examples/aws-budget).

Pin a release tag. From `aws-budget-v1.0.0` the module follows semantic versioning: a change that breaks existing callers (a renamed or removed input or output, or a change that replaces resources) bumps the major version, and the [changelog](CHANGELOG.md) says what changed.

## Design notes

- For the cost of a budget, see [AWS Budgets pricing](https://aws.amazon.com/aws-cost-management/aws-budgets/pricing/).
- Alerts go straight to email with no confirmation step. AWS sends them from a no-reply address, so allow it through spam filters.
- The Pluralsight sandbox has no Budgets, so this module is tested in plan mode only (mocked `terraform test`). Apply it in a real account.
- The provider is configured by the caller; this module has no provider block.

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
| [aws_budgets_budget.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/budgets_budget) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| actual\_thresholds | Alert when actual spend passes these percentages of the limit. | `list(number)` | <pre>[<br/>  80,<br/>  100<br/>]</pre> | no |
| alert\_emails | Email addresses that get the alerts (1 to 10). | `list(string)` | n/a | yes |
| cost\_filters | Limit the budget to matching costs, keyed by filter name (for example `{ TagKeyValue = ["user:project$demo"] }` or `{ Service = ["Amazon Elastic Compute Cloud - Compute"] }`). Empty tracks the whole account. | `map(list(string))` | `{}` | no |
| forecast\_threshold | Alert when forecast spend for the period passes this percentage of the limit. Null turns the forecast alert off. | `number` | `100` | no |
| limit\_amount | Spending limit per time\_unit, in limit\_unit (USD by default). | `number` | n/a | yes |
| limit\_unit | Currency of limit\_amount. | `string` | `"USD"` | no |
| name | Budget name, unique in the account. | `string` | n/a | yes |
| tags | Tags for the budget. | `map(string)` | `{}` | no |
| time\_unit | Budget period: MONTHLY, QUARTERLY or ANNUALLY. | `string` | `"MONTHLY"` | no |

## Outputs

| Name | Description |
|------|-------------|
| alerts | Alerts the budget sends, as `<ACTUAL|FORECASTED>:<percent>`. |
| budget\_id | Budget ID. |
| budget\_name | Budget name. |
<!-- END_TF_DOCS -->
