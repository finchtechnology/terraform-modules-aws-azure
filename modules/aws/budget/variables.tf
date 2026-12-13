variable "name" {
  description = "Budget name, unique in the account."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9 _.-]{0,99}$", var.name))
    error_message = "name must be 1 to 100 letters, digits, spaces, dots, hyphens or underscores."
  }
}

variable "limit_amount" {
  description = "Spending limit per time_unit, in limit_unit (USD by default)."
  type        = number

  validation {
    condition     = var.limit_amount > 0
    error_message = "limit_amount must be more than 0."
  }
}

variable "limit_unit" {
  description = "Currency of limit_amount."
  type        = string
  default     = "USD"
}

variable "time_unit" {
  description = "Budget period: MONTHLY, QUARTERLY or ANNUALLY."
  type        = string
  default     = "MONTHLY"

  validation {
    condition     = contains(["MONTHLY", "QUARTERLY", "ANNUALLY"], var.time_unit)
    error_message = "time_unit must be MONTHLY, QUARTERLY or ANNUALLY."
  }
}

variable "alert_emails" {
  description = "Email addresses that get the alerts (1 to 10)."
  type        = list(string)

  validation {
    condition     = length(var.alert_emails) >= 1 && length(var.alert_emails) <= 10 && alltrue([for e in var.alert_emails : can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", e))])
    error_message = "alert_emails must list 1 to 10 valid email addresses."
  }
}

variable "actual_thresholds" {
  description = "Alert when actual spend passes these percentages of the limit."
  type        = list(number)
  default     = [80, 100]

  validation {
    condition     = alltrue([for t in var.actual_thresholds : t > 0 && t <= 1000])
    error_message = "actual_thresholds must be percentages between 0 and 1000."
  }
}

variable "forecast_threshold" {
  description = "Alert when forecast spend for the period passes this percentage of the limit. Null turns the forecast alert off."
  type        = number
  default     = 100

  validation {
    condition     = var.forecast_threshold == null || try(var.forecast_threshold > 0 && var.forecast_threshold <= 1000, false)
    error_message = "forecast_threshold must be null or a percentage between 0 and 1000."
  }
}

variable "cost_filters" {
  description = "Limit the budget to matching costs, keyed by filter name (for example `{ TagKeyValue = [\"user:project$demo\"] }` or `{ Service = [\"Amazon Elastic Compute Cloud - Compute\"] }`). Empty tracks the whole account."
  type        = map(list(string))
  default     = {}
}

variable "tags" {
  description = "Tags for the budget."
  type        = map(string)
  default     = {}
}
