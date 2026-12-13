variable "name" {
  description = "Budget name, unique in the resource group."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9_-]{0,62}$", var.name))
    error_message = "name must be 1 to 63 letters, digits, hyphens or underscores."
  }
}

variable "resource_group_name" {
  description = "Name of the existing resource group the budget covers. This module never creates a resource group."
  type        = string
}

variable "amount" {
  description = "Spending limit per time_grain, in the billing currency."
  type        = number

  validation {
    condition     = var.amount > 0
    error_message = "amount must be more than 0."
  }
}

variable "time_grain" {
  description = "Budget period: Monthly, Quarterly or Annually."
  type        = string
  default     = "Monthly"

  validation {
    condition     = contains(["Monthly", "Quarterly", "Annually"], var.time_grain)
    error_message = "time_grain must be Monthly, Quarterly or Annually."
  }
}

variable "start_date" {
  description = "First day of the budget, the first of a month in RFC 3339 (for example `2027-01-01T00:00:00Z`). Null uses the first of the current month at creation; later changes to it are ignored."
  type        = string
  default     = null

  validation {
    condition     = var.start_date == null || can(regex("^\\d{4}-\\d{2}-01T00:00:00Z$", var.start_date))
    error_message = "start_date must be the first of a month, like 2027-01-01T00:00:00Z."
  }
}

variable "alert_emails" {
  description = "Email addresses that get the alerts (1 to 50)."
  type        = list(string)

  validation {
    condition     = length(var.alert_emails) >= 1 && length(var.alert_emails) <= 50 && alltrue([for e in var.alert_emails : can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", e))])
    error_message = "alert_emails must list 1 to 50 valid email addresses."
  }
}

variable "actual_thresholds" {
  description = "Alert when actual spend passes these percentages of the amount."
  type        = list(number)
  default     = [80, 100]

  validation {
    condition     = alltrue([for t in var.actual_thresholds : t > 0 && t <= 1000])
    error_message = "actual_thresholds must be percentages between 0 and 1000."
  }
}

variable "forecast_threshold" {
  description = "Alert when forecast spend for the period passes this percentage of the amount. Null turns the forecast alert off."
  type        = number
  default     = 100

  validation {
    condition     = var.forecast_threshold == null || try(var.forecast_threshold > 0 && var.forecast_threshold <= 1000, false)
    error_message = "forecast_threshold must be null or a percentage between 0 and 1000."
  }

  # Azure allows at most 5 notifications per budget.
  validation {
    condition     = length(var.actual_thresholds) + (var.forecast_threshold == null ? 0 : 1) <= 5
    error_message = "A budget takes at most 5 alerts: actual_thresholds plus the forecast alert."
  }
}
