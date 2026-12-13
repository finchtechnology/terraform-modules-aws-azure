# Mocked tests in plan mode only: the sandbox has no Budgets. Run with
#   terraform test -filter=tests/budget.mock.tftest.hcl

mock_provider "aws" {}

variables {
  name         = "finch-test-monthly"
  limit_amount = 20
  alert_emails = ["contact@finchtechsolutions.com"]
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_budgets_budget.this.budget_type == "COST" && aws_budgets_budget.this.time_unit == "MONTHLY"
    error_message = "Should be a monthly cost budget by default."
  }

  assert {
    condition     = tonumber(aws_budgets_budget.this.limit_amount) == 20 && aws_budgets_budget.this.limit_unit == "USD"
    error_message = "Limit should be 20 USD."
  }

  assert {
    condition     = output.alerts == ["ACTUAL:80", "ACTUAL:100", "FORECASTED:100"]
    error_message = "Default alerts: actual at 80% and 100%, forecast at 100%."
  }

  assert {
    condition     = length(aws_budgets_budget.this.notification) == 3 && alltrue([for n in aws_budgets_budget.this.notification : n.subscriber_email_addresses == toset(["contact@finchtechsolutions.com"]) && n.threshold_type == "PERCENTAGE"])
    error_message = "Every alert should go to alert_emails as a percentage of the limit."
  }

  assert {
    condition     = length(aws_budgets_budget.this.cost_filter) == 0
    error_message = "No cost filters by default (whole account)."
  }
}

run "no_forecast_and_filters" {
  command = plan

  variables {
    actual_thresholds  = [50]
    forecast_threshold = null
    cost_filters       = { TagKeyValue = ["user:project$demo"] }
  }

  assert {
    condition     = output.alerts == ["ACTUAL:50"]
    error_message = "forecast_threshold = null should drop the forecast alert."
  }

  assert {
    condition     = one(aws_budgets_budget.this.cost_filter).name == "TagKeyValue"
    error_message = "cost_filters should become cost_filter blocks."
  }
}

run "invalid_email" {
  command = plan

  variables {
    alert_emails = ["not-an-email"]
  }

  expect_failures = [var.alert_emails]
}

run "invalid_limit_and_period" {
  command = plan

  variables {
    limit_amount = 0
    time_unit    = "WEEKLY"
  }

  expect_failures = [var.limit_amount, var.time_unit]
}
