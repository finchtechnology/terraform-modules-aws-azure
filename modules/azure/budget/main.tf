data "azurerm_resource_group" "this" {
  name = var.resource_group_name
}

locals {
  notifications = concat(
    [for t in var.actual_thresholds : { type = "Actual", threshold = t }],
    var.forecast_threshold == null ? [] : [{ type = "Forecasted", threshold = var.forecast_threshold }],
  )

  start_date = coalesce(var.start_date, formatdate("YYYY-MM-01'T'00:00:00Z", plantimestamp()))
}

resource "azurerm_consumption_budget_resource_group" "this" {
  name              = var.name
  resource_group_id = data.azurerm_resource_group.this.id
  amount            = var.amount
  time_grain        = var.time_grain

  time_period {
    start_date = local.start_date
  }

  dynamic "notification" {
    for_each = local.notifications

    content {
      enabled        = true
      operator       = "GreaterThan"
      threshold      = notification.value.threshold
      threshold_type = notification.value.type
      contact_emails = var.alert_emails
    }
  }

  lifecycle {
    # The default start date moves with the clock; keep the one the budget was created with.
    ignore_changes = [time_period]
  }
}
