output "budget_id" {
  description = "Budget resource ID."
  value       = azurerm_consumption_budget_resource_group.this.id
}

output "alerts" {
  description = "Alerts the budget sends, as `<Actual|Forecasted>:<percent>`."
  value       = [for n in local.notifications : "${n.type}:${n.threshold}"]
}
