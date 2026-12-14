# azure/budget

A cost budget on an existing resource group that emails alerts when actual spend passes set percentages of the amount (80% and 100% by default) and when forecast spend for the period passes 100%.

## Usage

```hcl
module "budget" {
  source = "git::https://github.com/finchtechnology/terraform-modules-aws-azure.git//modules/azure/budget?ref=azure-budget-v1.0.0"

  name                = "demo-monthly"
  resource_group_name = "rg-demo"
  amount              = 20
  alert_emails        = ["contact@finchtechsolutions.com"]
}
```

A runnable example is in [examples/azure-budget](../../../examples/azure-budget).

Pin a release tag. From `azure-budget-v1.0.0` the module follows semantic versioning: a change that breaks existing callers (a renamed or removed input or output, or a change that replaces resources) bumps the major version, and the [changelog](CHANGELOG.md) says what changed.

## Design notes

- The budget covers one resource group, matching how Finch modules take an existing resource group and never create one.
- With `start_date` left null, the budget starts on the first of the current month. Terraform ignores later changes to the start date, so the budget isn't replaced every month.
- Azure allows at most 5 alerts per budget: `actual_thresholds` plus the forecast alert.
- Budgets are free in Azure. The Pluralsight sandbox has no cost or budget access, so this module is tested in plan mode only (mocked `terraform test`). Apply it in a real subscription.
- The provider is configured by the caller; this module has no provider block.

## Tests

```bash
terraform -chdir=modules/azure/budget test -filter=tests/budget.mock.tftest.hcl
```

The mocked tests need no Azure credentials and run on every pull request.

There are no apply-mode tests: the sandbox has no cost or budget access.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| terraform | >= 1.17 |
| azurerm | ~> 5.0 |

## Providers

| Name | Version |
|------|---------|
| azurerm | ~> 5.0 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [azurerm_consumption_budget_resource_group.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/consumption_budget_resource_group) | resource |
| [azurerm_resource_group.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/resource_group) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| actual\_thresholds | Alert when actual spend passes these percentages of the amount. | `list(number)` | <pre>[<br/>  80,<br/>  100<br/>]</pre> | no |
| alert\_emails | Email addresses that get the alerts (1 to 50). | `list(string)` | n/a | yes |
| amount | Spending limit per time\_grain, in the billing currency. | `number` | n/a | yes |
| forecast\_threshold | Alert when forecast spend for the period passes this percentage of the amount. Null turns the forecast alert off. | `number` | `100` | no |
| name | Budget name, unique in the resource group. | `string` | n/a | yes |
| resource\_group\_name | Name of the existing resource group the budget covers. This module never creates a resource group. | `string` | n/a | yes |
| start\_date | First day of the budget, the first of a month in RFC 3339 (for example `2027-01-01T00:00:00Z`). Null uses the first of the current month at creation; later changes to it are ignored. | `string` | `null` | no |
| time\_grain | Budget period: Monthly, Quarterly or Annually. | `string` | `"Monthly"` | no |

## Outputs

| Name | Description |
|------|-------------|
| alerts | Alerts the budget sends, as `<Actual|Forecasted>:<percent>`. |
| budget\_id | Budget resource ID. |
<!-- END_TF_DOCS -->
