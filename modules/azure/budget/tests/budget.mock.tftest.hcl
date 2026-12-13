# Mocked tests in plan mode only: the sandbox has no cost or budget access. Run with
#   terraform test -filter=tests/budget.mock.tftest.hcl

mock_provider "azurerm" {
  mock_data "azurerm_resource_group" {
    defaults = {
      id       = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"
      location = "eastus"
    }
  }
}

variables {
  name                = "finch-test-monthly"
  resource_group_name = "rg-test"
  amount              = 20
  alert_emails        = ["contact@finchtechsolutions.com"]
}

run "defaults" {
  command = plan

  assert {
    condition     = azurerm_consumption_budget_resource_group.this.amount == 20 && azurerm_consumption_budget_resource_group.this.time_grain == "Monthly"
    error_message = "Should be a monthly budget of 20."
  }

  assert {
    condition     = azurerm_consumption_budget_resource_group.this.resource_group_id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"
    error_message = "The budget should cover the given resource group."
  }

  assert {
    condition     = output.alerts == ["Actual:80", "Actual:100", "Forecasted:100"]
    error_message = "Default alerts: actual at 80% and 100%, forecast at 100%."
  }

  assert {
    condition     = can(regex("^\\d{4}-\\d{2}-01T00:00:00Z$", one(azurerm_consumption_budget_resource_group.this.time_period).start_date))
    error_message = "The default start date should be the first of the current month."
  }

  assert {
    condition     = alltrue([for n in azurerm_consumption_budget_resource_group.this.notification : tolist(n.contact_emails) == tolist(["contact@finchtechsolutions.com"]) && n.operator == "GreaterThan"])
    error_message = "Every alert should email alert_emails when spend goes over the threshold."
  }
}

run "custom_alerts" {
  command = plan

  variables {
    start_date         = "2027-01-01T00:00:00Z"
    actual_thresholds  = [50, 75, 90, 100]
    forecast_threshold = null
  }

  assert {
    condition     = output.alerts == ["Actual:50", "Actual:75", "Actual:90", "Actual:100"]
    error_message = "forecast_threshold = null should drop the forecast alert."
  }

  assert {
    condition     = one(azurerm_consumption_budget_resource_group.this.time_period).start_date == "2027-01-01T00:00:00Z"
    error_message = "start_date should be used when set."
  }
}

run "too_many_alerts" {
  command = plan

  variables {
    actual_thresholds = [50, 60, 70, 80, 90]
  }

  expect_failures = [var.forecast_threshold]
}

run "invalid_inputs" {
  command = plan

  variables {
    start_date   = "2027-01-15T00:00:00Z"
    alert_emails = ["nobody"]
    amount       = -1
  }

  expect_failures = [var.start_date, var.alert_emails, var.amount]
}
