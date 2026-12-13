output "budget_id" {
  description = "Budget ID."
  value       = aws_budgets_budget.this.id
}

output "budget_name" {
  description = "Budget name."
  value       = aws_budgets_budget.this.name
}

output "alerts" {
  description = "Alerts the budget sends, as `<ACTUAL|FORECASTED>:<percent>`."
  value       = [for n in local.notifications : "${n.type}:${n.threshold}"]
}
